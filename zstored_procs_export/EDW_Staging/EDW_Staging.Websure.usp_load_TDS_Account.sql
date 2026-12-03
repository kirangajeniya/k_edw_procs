-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_TDS_Account


--EXEC Websure.usp_load_TDS_Account
--SELECT * FROM EDW_Staging.Websure.tds_account where TransactionRef1 IN ('654983') -- zero records - investigate
--SELECT * FROM EDW_Staging.Websure.TDS_Account

	/***************************************************************************************************************************************************************************************
	**		Name:	Websure.usp_load_TDS_Account
	**		Desc:	This proc stages Websure.usp_load_TDS_Account data
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		???			???					Initial version.
	**		2021-01-25  Colin Daley			WEB-324: adding partition date logic so current period is staged, instead of all data
	**		2021-03-15	Colin Daley			SD-145044: partially rolling back WEB-324 for allocations as we were filtering out allocations which related to policies from previous periods
	**		2021-03-28  Colin Daley			SD-147683: if the partition date is > current date we override to use the start of the current month
	**		2021-05-12	Colin Daley			SD-152791: Changing Payee flag definition to use Payee input during claim settlement process
	**		2021-07-06	Max Hill			Replace filter based on partition date with configurable amount of days. Transactions from the end of months were being lost
	**		2021-07-20	Colin Daley			SD-160423 - revert to partition date (minus five days to cover any potential issues at month end). Configurable days doesn't work for allocations
	**    2024-02-15  SnGaikwad           SF-47 : Added newly bank account codes in the script.
  **    2024-07-11  SnGaikwad           SF-47 : Added update statement to update TransactionBranchCode to 'DUBLIN'.
  **    2024-11-26  Robert McGonigle    SD-314433 Change fx rate JOIN to use ISO Code.
  **    2025-10-20  Robert McGonigle    SD-366797 Switch ClosedAmount calcs to use COALESCE(NLTran.AmountOCY, NLTran.AmountSCY, NLTran.AmountLCY)
  **                                     as the settlement currency can be different from the original currency.
  ****************************************************************************************************************************************************************************************/

CREATE PROCEDURE Websure.usp_load_TDS_Account
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;


		/*get source_key for the current load*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key	FROM insight.dbo.sources WHERE source_name = 'Websure';

		/* Get current partition date */
 		DECLARE @vdt_partition_date DATETIME
		SELECT  @vdt_partition_date = -- SD-147683: if the partition date is > current date we override to use the start of the current month
									  CASE WHEN current_partition_date > GETDATE()
									  THEN DATEADD(month, DATEDIFF(month, 0, GETDATE()), 0) -- Use start of calendar month
									  ELSE current_partition_date - 5 -- Use partition date, less five days to deal with processing at end of month
									  END
		FROM    EDW_PREPROD.dbo.partition_manager
		WHERE   table_name = 'ALL'

		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10);
		SELECT  @max_available_rate_date = MAX(JoinMonth)	FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

--whether the account is a broker, payee etc.
IF EXISTS (SELECT *
           FROM tempdb.dbo.sysobjects
           WHERE id=OBJECT_ID('tempdb.dbo.#AccountCodeGroups'))
    DROP TABLE #AccountCodeGroups;

SELECT ag.AccountGroupCode, (CASE WHEN AccountCode IS NULL THEN '-9999'
                             WHEN AccountCode='' THEN '-9999'
                             --WHEN AccountCode = 'AW' THEN '-9999'
                             WHEN LEN(AccountCode)>7 THEN LEFT(AccountCode, 10)ELSE 'WEB'+AccountCode END) AS AccountCode, CASE WHEN ag.AccountGroupCode IN ('Brokers', 'BROKER', 'AWEBROKER', 'COMMISSION', 'BROKERHO') THEN 1 ELSE 0 END AS BrokerFlag, CASE WHEN ag.AccountGroupCode IN ('CLIENT') THEN 1 ELSE 0 END AS AssuredFlag, -- is this correct? Are these really 'assureds'?
    CASE WHEN payee.PayeeCode IS NOT NULL THEN 1 ELSE 0 END AS PayeeFlag,
    CASE WHEN ag.AccountGroupCode IN ('BANK') THEN 1 ELSE 0 END AS BankFlag
INTO #AccountCodeGroups
FROM AW_STG.websure.qryEDW_AccountGroup ag
     JOIN AW_STG.websure.qryEDW_Account a ON ag.AccountGroupCode=a.AccountGroupCode	 
	 -- Payee
	 LEFT JOIN (SELECT DISTINCT nlt.AccountCode as PayeeCode
				FROM aw_stg.websure.qryEDW_ClaimTransactions ctt
				LEFT JOIN aw_stg.websure.qryEDW_NLTransactions nlt on nlt.ClaimCode = ctt.ClaimCode and convert(varchar(10),nlt.PaymentRef) = convert(varchar(10),ctt.TransRef) and nlt.AccountCode NOT IN ('AW','UWACC1') 
				INNER JOIN aw_stg.websure.qryEDW_Account lkpPy on lkpPy.AccountCode = nlt.AccountCode) payee ON a.AccountCode = payee.PayeeCode
WHERE 1=1;

SELECT @max_available_rate_date=MAX(JoinMonth)
FROM EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

 TRUNCATE TABLE  EDW_Staging.Websure.TDS_Account

		INSERT	INTO EDW_Staging.Websure.TDS_Account
				(
				PolicySectionDetailCode	,
				RIPolicySectionDetailCode ,
				Time_TransactionDate	,
				Time_AccountingDate	,
				Time_ReportingDate	,
				Time_EntryDate	,
				Time_AccountedFromDate	,
				Time_AccountedToDate	,
				Time_AccountingPeriod	,
				Time_GeniusTransactionDate	,
				Participant_MinorParticipantCode	,
				JournalTypeCode	,
				TransactionTypeCode	,
				OrigCurrencyCode	,
				GrossRICode	,
				AuditNumber	,
				EDW_Audit_Number ,
				Concatenated_Unique_Identifier ,
				StatsLedgerSeq	,
				StatsHeaderSeq	,
				StatsPostingSeq	,
				StatsSectionSeq	,
				Participant_ShareOfWhole	,
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
				WriteOffSettlementCurrency	,
				WriteOffAmountSettlement	,
				WriteOffAmountOrig	,
				WriteOffAmountUSD	,
				TotAllocAmtOrig	,
				TotAllocAmtUSD	,
				ClosedAmountOrig	,
				ClosedAmountUSD	,
				SettlementDueDate	,
				Trans_Origin	,
				PayeeCode	,
				TransDesc	,
				AllocationStatus	,
				TransactionBranchCode	,
				TransactionBrokerCode	,
				TransactionInsurerCode	,
				TransactionAssuredCode	,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				PreAllocationGroup	,
				TransactionLineOfBusinessCode	,
				TransactionASLOB	,
				BankCode	,
				BankName ,
				transaction_reference ,
				cheque_number ,
				payment_type ,
				voucher_reference ,
				source_key	,
				EntryUserCode ,
				exchangerate ,
				reporting_currency_code_1 ,
				reporting_currency_rate_1 ,
				reporting_currency_code_2 ,
				reporting_currency_rate_2
				,PostingDate
				)

        

			-----Get all  the transactions  from qryEDW_NLTransactions

			-----Get all  the transactions  from qryEDW_NLTransactions

SELECT  (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(NLent.CertificateNumber,1,15), ''), '-9999')))+'/'+CAST(ISNULL(NLent.PolicyCode, '-9999') AS VARCHAR(10))) AS PolicySectionDetailCode,
	'-9999' AS RIPolicySectionDetailCode,
	CAST(d.new_transaction_date AS DATE) AS Time_TransactionDate,
	LEFT(trn_d.kalido_join_date, 7)+'D01' AS Time_AccountingDate,
	LEFT(trn_d.kalido_join_date, 7)+'D01' AS Time_ReportingDate,
	trn_d.kalido_join_date AS Time_EntryDate,
	ISNULL(com_d.kalido_join_date, '1900M01D01') AS Time_AccountedFromDate,
	ISNULL(exp_d.kalido_join_date, '1900M01D01') AS Time_AccountedToDate,
	LEFT(trn_d.kalido_join_date, 7) AS Time_AccountingPeriod, trn_d.kalido_join_date AS Time_GeniusTransactionDate,
	'-9999' AS Participant_MinorParticipantCode,
	CASE WHEN NLTran.TransType IN ('BGC', 'BGD') THEN '1'
	WHEN NLTran.TransType IN ('JNL') THEN '2'
	WHEN NLTran.TransType IN ('CL', 'RC') THEN '4' ELSE '3'
	END AS JournalTypeCode,
	CASE WHEN NLTran.TransType IN ('JNL') THEN 'JNL' ELSE 'CSH' END AS TransactionTypeCode,
	COALESCE(NLTran.OriginalCurrency, NLTran.SettlementCurrency, 'GBP') AS OrigCurrencyCode,
	'1' AS GrossRICode,
	NULL AS AuditNumber, --update this later
    NULL AS EDW_Audit_Number, NULL AS Concatenated_Unique_Identifier, --update this later
    NULL AS StatsLedgerSeq, NULL AS StatsHeaderSeq, '1' AS StatsPostingSeq, NULL AS StatsSectionSeq, NULL AS Participant_ShareOfWhole, -- need a value for this
    acg.AccountCode AS AccountMaster,
    --CASE WHEN acg.AccountGroupCode = 'CLIENT' THEN '-9999' ELSE acg.AccountCode END AS AccountMaster ,
    0.00 AS [SettlementExchangeDifferenceUSD], CASE WHEN NLTran.TransType='JNL' THEN NLTran.SettlementCurrency ELSE '-9999' END AS [WriteOffSettlementCurrency], NULL AS [WriteOffAmountSettlement],


    CASE WHEN NLTran.TransType='JNL' THEN CAST(NLTran.AmountSCY AS MONEY)ELSE 0 END AS WriteOffAmountOrig

    , CASE WHEN NLTran.TransType='JNL' THEN CAST(x.ExchangeRate * NLTran.AmountSCY AS MONEY)ELSE 0 END AS WriteOffAmountUSD

    , 0 AS TotAllocAmtOrig
    , 0 AS TotAllocAmtUSD

      --AmountOCY can be NULL, AmountSCY might not match AmountOCY - i.e. be a different currency
	  , CAST((COALESCE(NLTran.AmountOCY, NLTran.AmountSCY, NLTran.AmountLCY)) AS MONEY) AS ClosedAmountOrig

    , CAST((x.ExchangeRate * (COALESCE(NLTran.AmountOCY, NLTran.AmountSCY, NLTran.AmountLCY))) AS MONEY) AS ClosedAmountUSD
    
    , CAST(NLTran.DueDate AS DATE) AS SettlementDueDate
    
    , CASE WHEN NLTran.TransType IN ('BGC', 'BGD', 'JNL') THEN 'Q'
            WHEN NLTran.TransType IN ('CL') THEN 'D' ELSE 'C' END AS Trans_Origin, --ATT_TXN_ORIGIN

    CASE WHEN acg.PayeeFlag=1 THEN acg.AccountCode ELSE '-9999' END AS PayeeCode, '-9999' AS TransDesc, -- update with policy number later
    CASE WHEN NLTran.OutstandingSCY=0 THEN 2 -- Fully Allocated
    WHEN NLTran.OutstandingSCY=NLTran.AmountSCY THEN 1 -- Fully Unallocated
    ELSE 3 END AS AllocationStatus, -- Partially Allocated

    --'LONDON' AS TransactionBranchCode  -- old
      CASE WHEN NLTran.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
	    WHEN NLTran.DepartmentCode IN ('DUB') THEN 'DUBLIN'
	    ELSE 'LONDON'
	  END AS TransactionBranchCode  -- proposed

    , CASE WHEN acg.BrokerFlag=1 THEN acg.AccountCode ELSE '-9999' END AS TransactionBrokerCode
    , 'AWAE' AS TransactionInsurerCode
    , CASE WHEN acg.AssuredFlag=1 THEN acg.AccountCode ELSE '-9999' END AS TransactionAssuredCode
    , '-9999' AS NarrativeGroupCode
    , NLTran.TransID AS TransactionRef1,
    --NLTran.PaymentRef AS TransactionRef2 ,  -- this is the parent payment ref, i.e. the BGC/BGD ref
    NLTran.PaymentRef AS TransactionRef2, '-9999' AS CashTransactionType, -- what would be good in here?
    '-9999' AS PreAllocationGroup, '-9999' AS TransactionLineOfBusinessCode, -- need a value for this?
    '-9999' AS TransactionASLOB, CASE WHEN acg.BankFlag=1 THEN acg.AccountCode ELSE '-9999' END AS BankCode, '-9999' AS BankName, -- should have a value for this?
    NLTran.TransID AS transaction_reference, -- policy or receipt number
    --'CASH UNALLOCATED AMOUNT' AS cheque_number,  -- used for debuging
    CASE WHEN NLTran.TransType IN ('BGD', 'BGC') THEN 'Bank Cash Payment' ELSE 'LEDGER OPENING AMOUNT' END AS cheque_number, -- used for debuging
    CASE WHEN ISNULL(NLent.PayMethod, '-9999')='Q' THEN 'C'
    WHEN ISNULL(NLent.PayMethod, '-9999')!='-9999' THEN 'W' ELSE '-9999' END AS payment_type, NLTran.PaymentRef AS voucher_reference, -- not sure what would be useful to put in here
    11 AS source_key, dbo.IsNullOrBlank(RTRIM(LTRIM(NLTran.HandlerCode)), '-9999') AS EntryUserCode,
    --ex.ExchangeRate AS exchangerate ,
    --0 AS exchangerate ,--update this later
    x.ExchangeRate AS exchangerate, COALESCE(NLTran.OriginalCurrency, NLTran.SettlementCurrency, 'GBP') AS reporting_currency_code_1
	, (CASE WHEN NLTran.OriginalCurrency='GBP' THEN 1.00 ELSE 0 END) AS reporting_currency_rate_1
	, NULL AS reporting_currency_code_2, NULL AS reporting_currency_rate_2
	, --, CAST(NLTran.PostingDate AS DATE) AS PostingDate
    NLTran.PostingDate AS PostingDate
FROM AW_STG.websure.qryEDW_NLTransactions NLTran
     LEFT JOIN AW_STG.websure.qryEDW_Policy pol ON pol.PolicyCode=NLTran.PolicyCode
     INNER JOIN AW_STG.websure.qryEDW_NLEntry NLent ON NLent.PaymentRef=NLTran.PaymentRef
     LEFT JOIN DM_DataStandard.websure.TransactionTypeMap ty ON ty.websure_TransactionTypeCode=NLTran.TransType
     LEFT JOIN #AccountCodeGroups acg ON acg.AccountCode=(CASE WHEN NLTran.AccountCode IS NULL THEN '-9999'
                                                          WHEN NLTran.AccountCode='' THEN '-9999'
                                                          --WHEN NLTran.AccountCode = 'AW' THEN '-9999'
                                                          WHEN LEN(NLTran.AccountCode)>7 THEN LEFT(NLTran.AccountCode, 10)ELSE 'WEB'+NLTran.AccountCode END)
     LEFT OUTER JOIN ETL.dbo.day ent_d ON CAST(CAST(NLTran.PostingDate AS DATE) AS DATETIME)=ent_d.sql_date
     LEFT OUTER JOIN ETL.dbo.day com_d ON CAST(CAST((COALESCE(pol.CoverFrom, NLTran.PostingDate)) AS DATE) AS DATETIME)=com_d.sql_date
     LEFT OUTER JOIN ETL.dbo.day exp_d ON CAST(CAST((COALESCE(pol.CoverTo, NLTran.PostingDate)) AS DATE) AS DATETIME)=exp_d.sql_date
     CROSS APPLY AW_STG.dbo.get_transaction_date(NLTran.PostingDate, (COALESCE(pol.CoverFrom, NLTran.PostingDate))) d
     LEFT OUTER JOIN ETL.dbo.day trn_d ON CAST((CAST(d.new_transaction_date AS DATE)) AS DATETIME)=trn_d.sql_date
     LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x ON COALESCE(NLTran.OriginalCurrency, NLTran.SettlementCurrency, 'GBP')
	 = x.ISOCode COLLATE DATABASE_DEFAULT AND x.JoinMonth=(CASE WHEN trn_d.accounting_period_code>@max_available_rate_date THEN @max_available_rate_date ELSE trn_d.accounting_period_code END)
WHERE NLTran.PostingDate>=@vdt_partition_date
--AND NLTran.DepartmentCode = 'MAN'
AND NLTran.TransID NOT IN ('654983', '661013', '663813', '665973') -- TEMPORARY FIX TO AVOID INCLUDING A REVERSAL OF A TEST RECORD IN THE CURRENT PERIOD RMG 08/03/2023

 --AND (CASE WHEN NULLIF(NLTran.DepartmentCode, 'GUL') IS NULL AND (SUBSTRING(NLTran.AccountCode, 1, 2) = 'AW' OR    NLTran.AccountCode IN ('ABBEY','ARGO') ) THEN 'AWE' ELSE NLTran.DepartmentCode END = 'AWE')
      -- AND NLTran.TransType NOT IN ('BGC', 'BGD')
  --  AND NLTran.AmountSCY<>0 AND

UNION

--- Get the Allocations  from  AW_STG.websure.tblNLAlloc Parent Nested Allocation
SELECT  (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(NLent.CertificateNumber,1,15), ''), '-9999')))+'/'+CAST(COALESCE(NLent.PolicyCode, XT.PolicyCode, '-9999') AS VARCHAR(10))) AS PolicySectionDetailCode,
	'-9999' AS RIPolicySectionDetailCode,
	CAST(d.new_transaction_date AS DATE) AS Time_TransactionDate,
	LEFT(trn_d.kalido_join_date, 7)+'D01' AS Time_AccountingDate,
	LEFT(trn_d.kalido_join_date, 7)+'D01' AS Time_ReportingDate,
	trn_d.kalido_join_date AS Time_EntryDate,
	ISNULL(com_d.kalido_join_date, '1900M01D01') AS Time_AccountedFromDate,
	ISNULL(exp_d.kalido_join_date, '1900M01D01') AS Time_AccountedToDate,
	LEFT(trn_d.kalido_join_date, 7) AS Time_AccountingPeriod,
	trn_d.kalido_join_date AS Time_GeniusTransactionDate,
	'-9999' AS Participant_MinorParticipantCode,
	CASE WHEN NLTran.TransType IN ('BGC', 'BGD') THEN '1'
	WHEN NLTran.TransType IN ('JNL') THEN '2'
    WHEN NLTran.TransType IN ('CL', 'RC') THEN '4' ELSE '3'
	END AS JournalTypeCode,
	CASE WHEN NLTran.TransType IN ('JNL') THEN 'JNL' ELSE 'CSH' END AS TransactionTypeCode,
	COALESCE(NLTran.OriginalCurrency, NLTran.SettlementCurrency, 'GBP') AS OrigCurrencyCode,
	'1' AS GrossRICode,
	NULL AS AuditNumber, --update this later
    NULL AS EDW_Audit_Number, NULL AS Concatenated_Unique_Identifier, --update this later
    NULL AS StatsLedgerSeq, NULL AS StatsHeaderSeq, '1' AS StatsPostingSeq, NULL AS StatsSectionSeq, NULL AS Participant_ShareOfWhole, -- need a value for this
    acg.AccountCode AS AccountMaster,
    --CASE WHEN acg.AccountGroupCode = 'CLIENT' THEN '-9999' ELSE acg.AccountCode END AS AccountMaster ,
    0.00 AS [SettlementExchangeDifferenceUSD], CASE WHEN XT.TransType='JNL' THEN NLTran.SettlementCurrency ELSE '-9999' END AS [WriteOffSettlementCurrency], NULL AS [WriteOffAmountSettlement],
    --(CASE WHEN NLTran.TransType = 'JNL' THEN CAST(NLTran.AmountSCY AS MONEY)
    --WHEN NLTran.TransType != 'JNL' THEN CASE WHEN NLTran.OutstandingSCY != 0 THEN NLTran.OutstandingSCY END ELSE 0 END) AS [WriteOffAmountOrig] ,

    --CASE WHEN NLTran.TransType = 'BGC' AND acg.BankFlag = 1
    --   THEN (

    CASE WHEN XT.TransType='JNL' THEN CAST(XT.AmountSCY AS MONEY)ELSE 0 END AS WriteOffAmountOrig, CASE WHEN XT.TransType='JNL' THEN CAST(x.ExchangeRate * XT.AmountSCY AS MONEY)ELSE 0 END AS WriteOffAmountUSD,
	 ISNULL(P.Amount, 0) * -1 AS TotAllocAmtOrig
   , ISNULL(CAST((X.ExchangeRate * P.Amount) AS money),0 ) * -1 AS TotAllocAmtUSD,


	 	  ISNULL(P.Amount, 0) * -1   AS ClosedAmountOrig,-- pappulating Allocation amount

          ISNULL(CAST((x.ExchangeRate * P.Amount) AS money),0 ) * -1  AS ClosedAmountUSD

          , CAST(XT.DueDate AS DATE) AS SettlementDueDate, CASE WHEN XT.TransType IN ('BGC', 'BGD', 'JNL') THEN 'Q'
             WHEN XT.TransType IN ('CL') THEN 'D' ELSE 'C' END AS Trans_Origin, --ATT_TXN_ORIGIN
    CASE WHEN acg.PayeeFlag=1 THEN acg.AccountCode ELSE '-9999' END AS PayeeCode,xt.TransType  +'_Allocation' AS TransDesc, -- update with policy number later
    CASE WHEN XT.OutstandingSCY=0 THEN 2 -- Fully Allocated
    WHEN XT.OutstandingSCY=NLTran.AmountSCY THEN 1 -- Fully Unallocated
    ELSE 3 END AS AllocationStatus, -- Partially Allocated
    --'LONDON' AS TransactionBranchCode  -- old
    CASE
	  WHEN NLTran.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
	  WHEN NLTran.DepartmentCode IN ('DUB') THEN 'DUBLIN'
	  ELSE 'LONDON'
	END AS TransactionBranchCode,  -- proposed
    CASE WHEN acg.BrokerFlag=1 THEN acg.AccountCode ELSE '-9999' END AS TransactionBrokerCode
    , 'AWAE' AS TransactionInsurerCode, CASE WHEN acg.AssuredFlag=1 THEN acg.AccountCode ELSE '-9999' END AS TransactionAssuredCode
    , '-9999' AS NarrativeGroupCode, NLTran.TransID AS TransactionRef1,
    --NLTran.PaymentRef AS TransactionRef2 ,  -- this is the parent payment ref, i.e. the BGC/BGD ref
    ISNULL(P.OtherRef,NLent.PaymentRef)  AS TransactionRef2, '-9999' AS CashTransactionType, -- what would be good in here?
    '-9999' AS PreAllocationGroup, '-9999' AS TransactionLineOfBusinessCode, -- need a value for this?
    '-9999' AS TransactionASLOB, CASE WHEN acg.BankFlag=1 THEN acg.AccountCode ELSE '-9999' END AS BankCode, '-9999' AS BankName, -- should have a value for this?
    NLTran.TransID AS transaction_reference, -- policy or receipt number

    'CASH ALLOCATED AMOUNT' AS cheque_number, -- used for debuging
    CASE WHEN ISNULL(NLent.PayMethod, '-9999')='Q' THEN 'C'
    WHEN ISNULL(NLent.PayMethod, '-9999')!='-9999' THEN 'W' ELSE '-9999' END AS payment_type, NLTran.PaymentRef AS voucher_reference, -- not sure what would be useful to put in here
    11 AS source_key, dbo.IsNullOrBlank(RTRIM(LTRIM(NLTran.HandlerCode)), '-9999') AS EntryUserCode,

    x.ExchangeRate AS exchangerate, COALESCE(XT.OriginalCurrency, XT.SettlementCurrency, 'GBP') AS reporting_currency_code_1, (CASE WHEN XT.OriginalCurrency='GBP' THEN 1.00 ELSE 0 END) AS reporting_currency_rate_1, NULL AS reporting_currency_code_2, NULL AS reporting_currency_rate_2, --, CAST(NLTran.PostingDate AS DATE) AS PostingDate
    NLTran.PostingDate AS PostingDate
FROM AW_STG.websure.qryEDW_NLTransactions NLTran
     LEFT JOIN AW_STG.websure.qryEDW_Policy pol ON pol.PolicyCode=NLTran.PolicyCode
     LEFT OUTER JOIN AW_STG.websure.tblNLAlloc A ON A.ParentRef=NLTran.PaymentRef AND A.AccountID=NLTran.AccountCode
     LEFT OUTER JOIN AW_STG.websure.tblNLAlloc P ON P.ParentRef=NLTran.PaymentRef  AND P.AccountID=NLTran.AccountCode  AND a.OtherRef=p.OtherRef --Get the nested allocations
     LEFT OUTER JOIN AW_STG.websure.qryEDW_NLTransactions XT ON XT.PaymentRef=P.OtherRef AND P.AccountID=XT.AccountCode   AND NLTran.AccountCode =  XT.AccountCode
     INNER JOIN AW_STG.websure.qryEDW_NLEntry NLent ON NLent.PaymentRef=ISNULL(P.OtherRef, NLTran.PaymentRef)
     LEFT JOIN DM_DataStandard.websure.TransactionTypeMap ty ON ty.websure_TransactionTypeCode=NLTran.TransType
     LEFT JOIN #AccountCodeGroups acg ON acg.AccountCode=(CASE WHEN NLTran.AccountCode IS NULL THEN '-9999'
                                                          WHEN NLTran.AccountCode='' THEN '-9999'
                                                          --WHEN NLTran.AccountCode = 'AW' THEN '-9999'
                                                          WHEN LEN(NLTran.AccountCode)>7 THEN LEFT(NLTran.AccountCode, 10)ELSE 'WEB'+NLTran.AccountCode END)
     LEFT OUTER JOIN ETL.dbo.day ent_d ON CAST(CAST(ISNULL(A.PostingDate,P.PostingDate ) AS DATE) AS DATETIME)=ent_d.sql_date
     LEFT OUTER JOIN ETL.dbo.day com_d ON CAST(CAST((COALESCE(pol.CoverFrom, ISNULL(A.PostingDate,P.PostingDate ))) AS DATE) AS DATETIME)=com_d.sql_date
     LEFT OUTER JOIN ETL.dbo.day exp_d ON CAST(CAST((COALESCE(pol.CoverTo,ISNULL(A.PostingDate,P.PostingDate ))) AS DATE) AS DATETIME)=exp_d.sql_date
     CROSS APPLY AW_STG.dbo.get_transaction_date(ISNULL(A.PostingDate,P.PostingDate ), (COALESCE(pol.CoverFrom, ISNULL(A.PostingDate,P.PostingDate )))) d
     LEFT OUTER JOIN ETL.dbo.day trn_d ON CAST((CAST(d.new_transaction_date AS DATE)) AS DATETIME)=trn_d.sql_date
     CROSS APPLY AW_STG.dbo.get_transaction_date(xt.PostingDate, (COALESCE(pol.CoverFrom, xt.PostingDate))) FOR_USD
     LEFT OUTER JOIN ETL.dbo.day trn_USD ON CAST((CAST(FOR_USD.new_transaction_date AS DATE)) AS DATETIME)=trn_USD.sql_date
     LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x ON COALESCE(NLTran.OriginalCurrency, NLTran.SettlementCurrency, 'GBP') = x.ISOCode COLLATE DATABASE_DEFAULT AND x.JoinMonth=(CASE WHEN trn_USD.accounting_period_code>@max_available_rate_date THEN @max_available_rate_date ELSE trn_USD.accounting_period_code END)
 WHERE NLTran.PostingDate>=@vdt_partition_date
	  AND  XT.PostingDate>='2017-12-16'  --  we only want to count 2018/01 values
	  AND P.OtherRef IS NOT  NULL AND p.ParentRef IS NOT NULL
      AND ISNULL(P.OtherRef, A.OtherRef) IS NOT NULL
      AND NLTran.TransID NOT IN ('654983', '661013', '663813', '665973') -- TEMPORARY FIX TO AVOID INCLUDING A REVERSAL OF A TEST RECORD IN THE CURRENT PERIOD RMG 08/03/2023

--'654983',  -- original test transaction
--'661013', -- reversal of original test transaction
--'663813', -- second test transaction
--'665973' -- reversal of second test transaction
--674183  - third test transaction
--674413 -- reversal of third test transaction

  -- Remove Legacy Transaction  where  its related to Legacy Transaction


	 -- Remove Legacy Transaction  and data not in [EDW_Staging].[Websure].[Policy]
UPDATE   Websure.TDS_Account
SET  PolicySectionDetailCode ='-9999' ,cheque_number  ='Legacy Transaction'
WHERE PolicySectionDetailCode NOT IN (SELECT PolicyCode FROM [EDW_Staging].[Websure].[Policy]) AND PolicySectionDetailCode != '-9999/-9999'

--#SF-47: There are cases where a transaction has no associated policy or department, so we need to determine the branch based on the account code
UPDATE	EDW_Staging.Websure.TDS_Account
SET		TransactionBranchCode = 'DUBLIN'
WHERE	TransactionBranchCode != 'DUBLIN'
AND		AccountMaster IN ('IREEURBANK','IREUSDBANK')

--UPDATE   Websure.TDS_Account  SET  PolicySectionDetailCode ='-9999' ,cheque_number  ='Legacy Transaction'   WHERE PolicySectionDetailCode NOT IN (SELECT LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(PolicyCode AS  VARCHAR(10)) FROM AW_STG.[Websure].qryEDW_Policy) AND PolicySectionDetailCode != '-9999/-9999'

SELECT LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(PolicyCode AS  VARCHAR(10)) as PolicySectionDetailCode
into #websure_account_update2
FROM AW_STG.[Websure].qryEDW_Policy

CREATE NONCLUSTERED INDEX idx_websure_account_update2
ON #websure_account_update2 (PolicySectionDetailCode)

UPDATE   Websure.TDS_Account
SET  PolicySectionDetailCode ='-9999' ,cheque_number  ='Legacy Transaction'
WHERE PolicySectionDetailCode NOT IN (SELECT PolicySectionDetailCode FROM #websure_account_update2) AND PolicySectionDetailCode != '-9999/-9999'

UPDATE  Websure.TDS_Account
SET PolicySectionDetailCode ='-9999'
WHERE PolicySectionDetailCode ='-9999/-9999'

  -- Remove Legacy Transaction  where Bank side is not valid bank acount

--UPDATE   Websure.TDS_Account  SET  PolicySectionDetailCode ='-9999' ,cheque_number  ='Legacy Transaction'   WHERE
--voucher_reference NOT  IN
--  (SELECT    DISTINCT voucher_reference  FROM Websure.TDS_Account W INNER JOIN  AW_STG.websure.qryEDW_NLTransactions NLTran  ON NLTran.PaymentRef =W.TransactionRef2 WHERE

--  (CASE WHEN NULLIF(NLTran.DepartmentCode, 'GUL') IS NULL AND (SUBSTRING(NLTran.AccountCode, 1, 2) = 'AW' ) THEN 'AWE' ELSE NLTran.DepartmentCode END = 'AWE')
--  AND  NLTran.PostingDate>='2017-12-16' )

SELECT DISTINCT voucher_reference
into #websure_account_update
FROM Websure.TDS_Account W
INNER JOIN  AW_STG.websure.qryEDW_NLTransactions NLTran  ON NLTran.PaymentRef =W.TransactionRef2
WHERE
--this is filtering out non-AWE records - including Manchester...
  (CASE WHEN NULLIF(NLTran.DepartmentCode, 'GUL') IS NULL AND (SUBSTRING(NLTran.AccountCode, 1, 2) = 'AW' ) THEN 'AWE' ELSE NLTran.DepartmentCode END IN ('MAN', 'DUB', 'AWE'))
  AND  NLTran.PostingDate>='2017-12-16'

CREATE NONCLUSTERED INDEX idx_websure_account_update
ON #websure_account_update (voucher_reference)

UPDATE Websure.TDS_Account
SET PolicySectionDetailCode ='-9999' ,cheque_number  ='Legacy Transaction'
WHERE voucher_reference NOT IN (select * from #websure_account_update)

  -- Remove Legacy Transaction  where  its related to Legacy Transaction
  -- including for now.
  UPDATE R SET    r.BankName ='Legacy_R'   FROM Websure.TDS_Account r  WHERE cheque_number <> 'Legacy Transaction' AND voucher_reference IN (SELECT   voucher_reference   FROM Websure.TDS_Account  WHERE cheque_number = 'Legacy Transaction')
-- Enable this later  when we push this prod

 DELETE  FROM Websure.TDS_Account  WHERE cheque_number IN  (  'Legacy Transaction')

-- Update Allocated abount to  Bank Recept
UPDATE   M   SET TotAllocAmtUSD  = a.TotAllocAmtUSD ,M.TotAllocAmtOrig =A.TotAllocAmtOrig  FROM  Websure.TDS_Account M INNER JOIN (SELECT  SUM(CAST(TotAllocAmtOrig  AS MONEY)) TotAllocAmtOrig ,SUM(CAST(TotAllocAmtUSD AS MONEY)) AS TotAllocAmtUSD ,AccountMaster,voucher_reference FROM
Websure.TDS_Account WHERE  cheque_number  ='CASH ALLOCATED AMOUNT'
GROUP BY AccountMaster,voucher_reference  ) A ON A.voucher_reference =M.voucher_reference AND a.AccountMaster =M.AccountMaster
   WHERE  cheque_number  <> 'CASH ALLOCATED AMOUNT'




 -- Update Allocated abount to  Bank Recept to Bank code

UPDATE   M   SET TotAllocAmtUSD  = a.TotAllocAmtUSD *-1 ,M.TotAllocAmtOrig =A.TotAllocAmtOrig * -1  FROM  Websure.TDS_Account M INNER JOIN (SELECT  SUM(CAST(TotAllocAmtOrig  AS MONEY)) TotAllocAmtOrig ,SUM(CAST(TotAllocAmtUSD AS MONEY)) AS TotAllocAmtUSD , voucher_reference FROM
Websure.TDS_Account WHERE  cheque_number  ='Bank Cash Payment'    AND  Right(bankcode,4) <>'Bank'  AND TotAllocAmtOrig <>'0.00'
GROUP BY  voucher_reference   ) A ON A.voucher_reference =M.voucher_reference   AND a.TotAllocAmtOrig <>'0.00' AND  Right(bankcode,4) ='Bank'
   WHERE   cheque_number  ='Bank Cash Payment'




--UPDATE   M   SET TotAllocAmtUSD  = a.TotAllocAmtUSD *-1 ,M.TotAllocAmtOrig =A.TotAllocAmtOrig *-1  FROM  Websure.TDS_Account M INNER JOIN (SELECT  SUM(CAST(TotAllocAmtOrig  AS MONEY)) TotAllocAmtOrig ,SUM(CAST(TotAllocAmtUSD AS MONEY)) AS TotAllocAmtUSD ,AccountMaster,TransactionRef2 FROM
--Websure.TDS_Account WHERE  cheque_number  ='CASH ALLOCATED AMOUNT'
--GROUP BY AccountMaster,TransactionRef2  ) A ON A.TransactionRef2 =M.voucher_reference AND a.AccountMaster =M.AccountMaster
--   WHERE  cheque_number  <> 'CASH ALLOCATED AMOUNT'




--UPDATE   M   SET TotAllocAmtUSD  = a.TotAllocAmtUSD *-1 ,M.TotAllocAmtOrig =A.TotAllocAmtOrig * -1  FROM  Websure.TDS_Account M INNER JOIN (SELECT  SUM(CAST(TotAllocAmtOrig  AS MONEY)) TotAllocAmtOrig ,SUM(CAST(TotAllocAmtUSD AS MONEY)) AS TotAllocAmtUSD ,TransactionRef2 FROM
--Websure.TDS_Account WHERE  cheque_number  ='LEDGER OPENING AMOUNT'    AND    AccountMaster <>'WEBAW'
--GROUP BY TransactionRef2  ) A ON A.TransactionRef2 =M.voucher_reference  AND a.TotAllocAmtOrig <>'0.00' AND    AccountMaster ='WEBAW'
--   WHERE   cheque_number  ='LEDGER OPENING AMOUNT'




--- Set CashTransactionType BANK

UPDATE   a  SET  a.CashTransactionType ='BANK'   FROM Websure.TDS_Account A  INNER JOIN   EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.ACCT_MSTR_CD = AccountMaster   COLLATE SQL_Latin1_General_CP1_CI_AS  WHERE  acct_cd IN ('10803','10801','10808','10812','10813')
 AND a.cheque_number ='Bank Cash Payment'



---Set CashTransactionType BANK_Aloc


 UPDATE   a  SET  a.CashTransactionType ='BANK_Aloc' FROM  Websure.TDS_Account  A INNER JOIN   EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.ACCT_MSTR_CD = A.AccountMaster   COLLATE SQL_Latin1_General_CP1_CI_AS
INNER JOIN (
   SELECT   voucher_reference FROM Websure.TDS_Account INNER JOIN   EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.ACCT_MSTR_CD = AccountMaster   COLLATE SQL_Latin1_General_CP1_CI_AS  WHERE   acct_cd IN ('10803','10801','10808','10812','10813')
 AND  cheque_number ='Bank Cash Payment') B  -- Bank Cash (recevebles and Payments)
ON B.voucher_reference =A.voucher_reference
 WHERE  acct_cd ='14001'
AND  cheque_number ='CASH ALLOCATED AMOUNT'


---Set CashTransactionType BANK_AbbyAgro


 UPDATE   a  SET  a.CashTransactionType ='BANK_AbbyAgro' FROM  Websure.TDS_Account  A   INNER JOIN   EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act

ON act.ACCT_MSTR_CD = A.AccountMaster   COLLATE SQL_Latin1_General_CP1_CI_AS
INNER JOIN (
   SELECT   voucher_reference FROM Websure.TDS_Account INNER JOIN   EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.ACCT_MSTR_CD = AccountMaster   COLLATE SQL_Latin1_General_CP1_CI_AS  WHERE  acct_cd ='23108'
 AND  cheque_number ='Bank Cash Payment') B  -- Bank Cash (recevebles and Payments)
ON B.voucher_reference =A.voucher_reference
 WHERE   acct_cd IN ('10803','10801') AND  cheque_number ='Bank Cash Payment'

---Set CashTransactionType AbbyAgro_Alloc

 UPDATE A
SET A.CashTransactionType='AbbyAgro_Alloc'
FROM Websure.TDS_Account A
     INNER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act ON act.ACCT_MSTR_CD=A.AccountMaster COLLATE SQL_Latin1_General_CP1_CI_AS
     INNER JOIN(SELECT voucher_reference
                FROM Websure.TDS_Account
                     INNER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act ON act.ACCT_MSTR_CD=AccountMaster COLLATE SQL_Latin1_General_CP1_CI_AS
                WHERE ACCT_CD='23108' AND cheque_number='Bank Cash Payment')B -- Bank Cash (recevebles and Payments)
    ON B.voucher_reference=A.voucher_reference
WHERE ACCT_CD='23108' AND cheque_number='CASH ALLOCATED AMOUNT';


   UPDATE  EDW_Staging.Websure.TDS_Account
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(PolicySectionDetailCode,
											AccountMaster,
											TransactionRef1,
											TransactionRef2,
											CAST(PostingDate AS DATE),'_RFA_',
                      ClosedAmountOrig
											)) AS VARCHAR(20)),
				Concatenated_Unique_Identifier = CAST(CONCAT(PolicySectionDetailCode,'_',
											AccountMaster,'_',
											TransactionRef1,'_',
											TransactionRef2,'_',
											CAST(PostingDate AS DATE),'_RFA_',
                      ClosedAmountOrig
											)	AS VARCHAR(200))
        WHERE   source_key = 11

		/*Gather info for etl_controller*/

        SELECT @vn_rows_processed = COUNT(*) FROM EDW_Staging.Websure.TDS_Account;
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);

        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );

			/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;

