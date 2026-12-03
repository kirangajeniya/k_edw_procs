-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_Cash_Websure



--EXEC Accounting.[AT].[usp_getat_Cash_Websure] @SrcSystem = 'Websure'

/*
DECLARE @Period datetime = at.get_accounting_period()
SELECT @Period
*/
--SELECT * FROM Accounting.at.SubLedger_Details WHERE AccountingTreatmentID = 900524 AND SourceSystem = 'Websure' AND Period = 2018008

CREATE   PROCEDURE  [AT].[usp_getat_Cash_Websure]
@SrcSystem VARCHAR(25)
AS 

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
    @Period datetime = at.get_accounting_period(),
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#BankResults') )
      DROP TABLE #BankResults;
	   
--get the 'parent' values from RSDA
SELECT --AM.AccountingTreatmentID ,
900524 AS AccountingTreatmentID,
CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  atc.ACCT_CD  AS AccountCode ,
                            CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,
                            --RDA.CLSD_AMT_USD * AM.Multiplier Amount ,
							RDA.CLSD_AMT_USD AS Amount ,
                            --AM.CreditDebit AS DebitCredit ,
                            --AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDA.CLSD_AMT_orig * AM.Multiplier otheramount ,
							RDA.CLSD_AMT_orig AS otheramount ,
                            --CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            --AM.JournalSource ,
                            --AM.TransactionReference ,
                            --AM.[Description]   AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,
                            ISNULL(RDA.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            --AM.PolicySource AS SourceSystem ,
                            MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
                            --( (RDA.CLSD_AMT_orig * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
							( (RDA.CLSD_AMT_orig ) * RPTCURR1 ) AS ReportingAmount_3 ,
                            --( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                           
							( (RDA.CLSD_AMT_orig) * RPTCURR2 ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            RDA.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8 ,
                            NULL AS GD9  
							,ATC.MNR_AC_TYPE
							, rda.TRANSACTION_REFERENCE
							, rda.TRANS_REF1
							, rda.TRANS_REF2
							, rda.TransDesc
							, rda.voucher_reference
							, rda.cheque_number
							--, RDA.ACCT_MSTR_OID 
INTO #BankResults
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA --CHECKd
--FROM      sandbox.WHSUSR.RS_DIRECT_ACCOUNT_Pre4975 RDA
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID                            
                            inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = RDA.TXN_TYPE_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW  ATC ON ATC.BE_ID = RDA.ACCT_MSTR_OID  
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID                            
							--this join creates our duplicates. I don't think we need this now as we the cash AT for websure is very source specific.
                           --INNER JOIN at.UTF_Get_AT_Meta(900524, 'websure') AM ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE    
WHERE   RDA.CLSD_AMT_orig       <> 0  
 AND mt1.TXN_TYPE_CD IN ('CSH')
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.MNR_AC_TYPE IN ('BNK' ) --our write-offs are assigned to BRK, is that good?
  --and ATC.MNR_AC_TYPE IN ('BNK') --MNR_AC_TYPE set to WOF for write-offs in EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW
AND RDA.TransDesc <> 'BANK' 
 AND RDA.accounting_period_date = @PERIOD
 AND RDA.source_key = 11
ORDER BY rda.TRANSACTION_REFERENCE


-- so now we have our bank entries, lets aggregate the child entries, they will go under account code 14001
--We don't expect the USD amounts to match, as the recv entries might've been logged in different periods
--Missing: R0014033	6509.19 - 2017 entry

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#RecvResults') )
      DROP TABLE #RecvResults;

--rsda
SELECT 
CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  act.ACCT_CD  AS AccountCode ,
 voucher_reference, SUM(rsda.CLSD_AMT_USD) AS USDAmount, SUM(CAST(CLSD_AMT_ORIG AS MONEY)) AS OtherAmount,
                             CONVERT(VARCHAR(8), rsda.accounting_period_date, 112) AS TransactionDate,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            CONVERT(VARCHAR(10), UPPER(rsda.MBU)) AS LegalEntity ,
                            ISNULL(rsda.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            'Unknown' AS PolicyNumber,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
							( SUM(rsda.CLSD_AMT_orig ) * MAX(RPTCURR1) ) AS ReportingAmount_3 ,
							( SUM(rsda.CLSD_AMT_orig) * MAX(RPTCURR2) ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            rsda.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8,
                            NULL AS GD9
INTO #RecvResults
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rsda
LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.BE_ID = rsda.ACCT_MSTR_OID  
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = rsda.ORIG_ORIG_CURR_OID  
WHERE cheque_number = 'CASH ALLOCATED AMOUNT'
AND rsda.source_key = 11
AND voucher_reference COLLATE DATABASE_DEFAULT IN (SELECT DISTINCT voucher_reference FROM #BankResults)
AND act.ACCT_MSTR_CD IN ('WEBABBEY', 'WEBARGO', 'WEBAW')
GROUP BY act.ACCT_CD, voucher_reference, CONVERT(VARCHAR(8), rsda.accounting_period_date, 112), CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD))
, CONVERT(VARCHAR(10), UPPER(rsda.MBU)), ISNULL(rsda.L01, ''), ISNULL(L02, ''), ISNULL(L03, ''), ISNULL(L04, ''), ISNULL(L05, ''), ISNULL(L06, '')
, ISNULL(L07, ''), ISNULL(L08, ''), ISNULL(L09, ''), ISNULL(L10, ''), TRANSACTIONICP, rsda.GD1, rsda.auditnumber, rsda.GD8

UNION
--write offs
--can we get the rsda write off amounts here also? They are excluded from the above list as they are assigned to broker account codes. Not sure if that is correct.
SELECT 
CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period, 112),5,2)AS  VARCHAR(10))  AS Period, 
         --                 CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  end AS AccountCode ,
		                  act.ACCT_CD  AS AccountCode ,
 voucher_reference, SUM(rsda.CLSD_AMT_USD * -1) AS USDAmount, SUM(CAST(CLSD_AMT_ORIG AS MONEY) * -1) AS OtherAmount,
                             CONVERT(VARCHAR(8), rsda.accounting_period_date, 112) AS TransactionDate,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            CONVERT(VARCHAR(10), UPPER(rsda.MBU)) AS LegalEntity ,
                            ISNULL(rsda.L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            'Unknown' AS PolicyNumber,
                            TRANSACTIONICP ,
                            NULL AS CommissionICP ,
                            NULL AS FetICP ,
							( SUM(rsda.CLSD_AMT_orig ) * MAX(RPTCURR1) ) AS ReportingAmount_3 ,
							( SUM(rsda.CLSD_AMT_orig) * MAX(RPTCURR2) ) AS ReportingAmount_4 ,    
                            GD1 AS GeneralDesc ,
                            rsda.auditnumber AS AUDIT_NBR ,
                            GD8 as GD8,
                            NULL AS GD9
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rsda
LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW act
ON act.BE_ID = rsda.ACCT_MSTR_OID  
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = rsda.ORIG_ORIG_CURR_OID  
WHERE 1 = 1
AND cheque_number = 'CASH ALLOCATED AMOUNT'
AND rsda.source_key = 11
AND voucher_reference COLLATE DATABASE_DEFAULT IN (SELECT DISTINCT voucher_reference FROM #BankResults)
--AND act.ACCT_MSTR_CD IN ('WEBABBEY', 'WEBARGO', 'WEBAW')
AND rsda.TransDESC = 'WRITE OFF'
GROUP BY act.ACCT_CD, voucher_reference, CONVERT(VARCHAR(8), rsda.accounting_period_date, 112), CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD))
, CONVERT(VARCHAR(10), UPPER(rsda.MBU)), ISNULL(rsda.L01, ''), ISNULL(L02, ''), ISNULL(L03, ''), ISNULL(L04, ''), ISNULL(L05, ''), ISNULL(L06, '')
, ISNULL(L07, ''), ISNULL(L08, ''), ISNULL(L09, ''), ISNULL(L10, ''), TRANSACTIONICP, rsda.GD1, rsda.auditnumber, rsda.GD8, rsda.TransDESC
ORDER BY act.ACCT_CD, voucher_reference


-- a monthly test: cash at balances.

--What is our logic here? The totals don't match, get the 2017 data. Totals still don't match? Raise error? Assume it will be noted at month end?
--Let's see what our missing allocation talk shakes out.

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#BankResultsByPaymentRef') )
      DROP TABLE #BankResultsByPaymentRef;

SELECT voucher_reference, SUM(amount) AS USDAmount, SUM(otheramount) AS OtherAmount INTO #BankResultsByPaymentRef FROM #BankResults GROUP BY voucher_reference ORDER BY voucher_reference

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#RecvResultsByPaymentRef') )
      DROP TABLE #RecvResultsByPaymentRef;

SELECT voucher_reference, SUM(USDAmount) AS USDAmount, SUM(OtherAmount) AS OtherAmount INTO #RecvResultsByPaymentRef FROM #RecvResults GROUP BY voucher_reference ORDER BY voucher_reference

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#PaymentRefsWithDiffs') )
      DROP TABLE #PaymentRefsWithDiffs;

SELECT bk.voucher_reference, CAST('' AS VARCHAR(3)) AS OriginalCurrency
, bk.USDAmount AS BankUSDAmount, rec.USDAmount AS RecvUSDAmount
, bk.OtherAmount AS BankOtherAmount, rec.OtherAmount AS RecvOtherAmount
, (bk.OtherAmount + ISNULL(rec.OtherAmount, CAST(0 AS MONEY))) AS OtherAmountDiff
, (bk.USDAmount + ISNULL(rec.USDAmount, CAST(0 AS MONEY))) AS USDAmountDiff
, CAST(0 AS MONEY) AS OtherAmount2017
, CAST(0 AS MONEY) AS USDAmount2017
, CAST(0 AS MONEY) AS OtherAmountMissingAllocation
, CAST(0 AS MONEY) AS OtherAmountPaymentTooSmall
, CAST(0 AS MONEY) AS WriteOffAmount
, CAST(0 AS MONEY) AS RecvOtherAmountWithWriteOff
, CAST(0 AS MONEY) AS RecvOtherAmountWith2017Amount
, CAST(0 AS MONEY) AS AdjustedRecvOtherAmount
, CAST(0 AS MONEY) AS AdjustedRecvUSDAmount
, CAST(0 AS MONEY) AS AdjustedDiffOtherAmount
, CAST(0 AS MONEY) AS AdjustedDiffUSDAmount
INTO #PaymentRefsWithDiffs
FROM #BankResultsByPaymentRef bk
LEFT JOIN #RecvResultsByPaymentRef rec
ON bk.voucher_reference = rec.voucher_reference
WHERE ((bk.OtherAmount + ISNULL(rec.OtherAmount, CAST(0 AS MONEY))) != 0)-- OR (bk.USDAmount + ISNULL(rec.USDAmount, CAST(0 AS MONEY))) != 0 )


--give me the 2017 values for the refs with diffs.
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#PaymentRefs2017Values') )
      DROP TABLE #PaymentRefs2017Values;

SELECT al.ParentRef, nlt.PaymentRef, CAST(nlt.AmountSCY AS MONEY) AS AmountSCY
, CAST(0.0 AS MONEY) AS AmountUSD
, nlt.OriginalCurrency, nlt.PostingDate, pol.CoverFrom
INTO #PaymentRefs2017Values
FROM AW_STG.Websure.tblNLAlloc al
JOIN AW_STG.Websure.qryEDW_NLTransactions nlt
ON al.OtherRef = nlt.PaymentRef
AND nlt.AccountCode IN ('ABBEY', 'AW')
JOIN AW_STG.Websure.qryEDW_Policy pol
ON nlt.PolicyCode = pol.PolicyCode
WHERE al.ParentRef COLLATE DATABASE_DEFAULT IN (SELECT voucher_reference FROM #PaymentRefsWithDiffs)
AND (nlt.PostingDate < '2017-12-16' OR pol.CoverFrom < '2017-12-16')
ORDER BY al.ParentRef, nlt.PaymentRef, nlt.AmountSCY, nlt.OriginalCurrency, nlt.PostingDate, pol.CoverFrom

DECLARE @periodString VARCHAR(8) = CONVERT(VARCHAR(8), @period, 112)
SET @periodString = (SUBSTRING(@periodString, 1,4) + '/' + SUBSTRING(@periodString, 5, 2))
--SELECT @periodString

--update the USD values for the 2017 values using the current exchange rate
UPDATE atr
SET AmountUSD = CAST((atr.AmountSCY * fx.ExchangeRate) AS decimal(15, 3))
--SELECT atr.AmountSCY, fx.CurrencyCode
FROM #PaymentRefs2017Values atr
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx
ON @periodString = fx.JoinMonth
AND atr.OriginalCurrency = fx.CurrencyCode COLLATE DATABASE_DEFAULT
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#PaymentRefs2017ValuesAggregate') )
      DROP TABLE #PaymentRefs2017ValuesAggregate;

SELECT ParentRef, OriginalCurrency, SUM(AmountSCY) AS OtherAmount, SUM(AmountUSD) AS Amount
INTO #PaymentRefs2017ValuesAggregate
FROM #PaymentRefs2017Values
GROUP BY ParentRef, OriginalCurrency

UPDATE dif
SET dif.OtherAmount2017 = pr2017.OtherAmount
, dif.USDAmount2017 = pr2017.Amount
, dif.OriginalCurrency = pr2017.OriginalCurrency
FROM #PaymentRefsWithDiffs dif
JOIN #PaymentRefs2017ValuesAggregate pr2017
ON dif.voucher_reference = pr2017.ParentRef COLLATE DATABASE_DEFAULT


UPDATE #PaymentRefsWithDiffs
SET AdjustedRecvOtherAmount = ISNULL(RecvOtherAmount, CAST(0 AS MONEY)) + OtherAmount2017-- - WriteOffAmount
, AdjustedRecvUSDAmount = ISNULL(RecvUSDAmount, CAST(0 AS MONEY)) + USDAmount2017-- - WriteOffAmount

UPDATE #PaymentRefsWithDiffs
SET AdjustedDiffOtherAmount = BankOtherAmount + AdjustedRecvOtherAmount
, AdjustedDiffUSDAmount = BankUSDAmount + AdjustedRecvUSDAmount


    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#ATResults') )
      DROP TABLE #ATResults;

CREATE TABLE #ATResults(
	[AccountingTreatmentID] [int] NOT NULL,
	[Period] [varchar](7) NOT NULL,
    [AccountCode] [varchar](25) NOT NULL,
    [TransactionDate] [int] NOT NULL,
    [Amount] [decimal](15, 3) NOT NULL,
    [DebitCredit] [char](1) NOT NULL,
    [ConversionCode] [varchar](5) NOT NULL,
    [ConversionRate] [numeric](12, 8) NULL,
    [OtherAmount] [decimal](15, 3) NOT NULL,
    [JournalType] [varchar](5) NOT NULL,
    [JournalSource] [varchar](5) NOT NULL,
    [TransactionReference] [varchar](100) NULL,
    [Description] [VARCHAR](100) NULL,
    [LegalEntity] [VARCHAR](15) NOT NULL,
    [L_01] [VARCHAR](15) NULL,
    [L_02] [VARCHAR](15) NULL,
    [L_03] [VARCHAR](15) NULL,
    [L_04] [VARCHAR](15) NULL,
    [L_05] [VARCHAR](15) NULL,
    [L_06] [VARCHAR](15) NULL,
    [L_07] [VARCHAR](15) NULL,
    [L_08] [VARCHAR](15) NULL,
    [L_09] [VARCHAR](15) NULL,
    [L_10] [VARCHAR](15) NULL,
    [SubjectToPooling] [BIT] NOT NULL,
    [SubjectToICP] [BIT] NOT NULL,
    [SubjectToICPAssumption] [BIT] NOT NULL,
    [DueDate] [SMALLDATETIME] NULL,
    [DateAdded] [SMALLDATETIME] NOT NULL,
    [CATA_LOB] [VARCHAR](15) NULL,
    [SourceSystem] [VARCHAR](25) NOT NULL,
    [Policy_Number] [VARCHAR](75) NULL,
    [PaymentMethod] [VARCHAR](25) NULL,
    [ICPPercentage] [DECIMAL](20, 5) NULL,
    [CommissionICPPercent] [DECIMAL](20, 5) NULL,
    [FETICPPercent] [DECIMAL](20, 5) NULL,
    [ReportingAmount_3] [DECIMAL](15, 3) NULL,
    [ReportingAmount_4] [DECIMAL](15, 3) NULL,
    [GeneralDesc] [VARCHAR](25) NOT NULL,
    [AUDIT_NBR] [VARCHAR](255) NOT NULL,
    [AT_RECON_ID] [VARCHAR](55) NOT NULL,
    [GD9] [VARCHAR](15) NULL,
    [GD8] [VARCHAR](15) NULL,
	RecordDesc [VARCHAR](15) NULL
)

--insert bank amounts

INSERT INTO #ATResults (AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount
, JournalType, JournalSource, TransactionReference, Description, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, SourceSystem
, Policy_Number, ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, AT_RECON_ID
, GD9, GD8, RecordDesc)
SELECT AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, 'X' AS DebitCredit, ConversionCode, NULL AS ConversionRate, OtherAmount
, 'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, 'ACCOUNT RECEIVABLE - WEBSURE' AS DESCRIPTION, LegalEntity
, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, 'Websure' AS SourceSystem
, voucher_reference AS PLCY_NBR, TRANSACTIONICP, CommissionICP, FetICP, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, CAST(AccountingTreatmentID AS VARCHAR(26)) COLLATE DATABASE_DEFAULT + '_' 
+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID, Period, TransactionDate, ConversionCode, ConversionRate
, LegalEntity, SubjectToPooling, SubjectToICP, L01, L02, L03, L04, L05, L06, L07
, L08, L09, L10, GeneralDesc, GD9, GD8, DateAdded, TRANSACTIONICP, CommissionICP, FetICP, SubjectToICPAssumption ) AS VARCHAR(25)) COLLATE DATABASE_DEFAULT
 + '_' + LegalEntity  COLLATE DATABASE_DEFAULT + '_' + right(Period,2)  COLLATE DATABASE_DEFAULT AS AT_RECON_ID
, GD9 , GD8, 'BANK' AS RecordDesc
FROM #BankResults


--insert receivables

INSERT INTO #ATResults (AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount
, JournalType, JournalSource, TransactionReference, Description, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, SourceSystem
, Policy_Number, ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, AT_RECON_ID
, GD9, GD8, RecordDesc)
SELECT 900524 AS AccountingTreatmentID, Period, AccountCode, TransactionDate, USDAmount AS Amount, 'X' AS DebitCredit, ConversionCode, NULL AS ConversionRate, OtherAmount
, 'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, 'ACCOUNT RECEIVABLE - WEBSURE' AS DESCRIPTION, LegalEntity
, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, 'Websure' AS SourceSystem
, voucher_reference AS PLCY_NBR, TRANSACTIONICP, CommissionICP, FetICP, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, CAST(900524 AS VARCHAR(26)) COLLATE DATABASE_DEFAULT + '_' 
+ CAST(DENSE_RANK() OVER ( ORDER BY Period, TransactionDate, ConversionCode, ConversionRate
, LegalEntity, SubjectToPooling, SubjectToICP, L01, L02, L03, L04, L05, L06, L07
, L08, L09, L10, GeneralDesc, GD9, GD8, DateAdded, TRANSACTIONICP, CommissionICP, FetICP, SubjectToICPAssumption ) AS VARCHAR(25)) COLLATE DATABASE_DEFAULT
 + '_' + LegalEntity  COLLATE DATABASE_DEFAULT + '_' + right(Period,2)  COLLATE DATABASE_DEFAULT AS AT_RECON_ID
, GD9 , GD8, 'RECV' AS RecordDesc
FROM #RecvResults

--SELECT * FROM #ATResults

--insert 2017 values
INSERT INTO #ATResults (AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount
, JournalType, JournalSource, TransactionReference, Description, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, SourceSystem
, Policy_Number, ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, AT_RECON_ID
, GD9, GD8, RecordDesc)
SELECT 900524 AS AccountingTreatmentID, Period, 14001 AS AccountCode, TransactionDate
, dif.USDAmount2017 AS Amount, 'X' AS DebitCredit, ConversionCode, NULL AS ConversionRate, OtherAmount2017 AS OtherAmount
, 'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, 'ACCOUNT RECEIVABLE - WEBSURE' AS DESCRIPTION, LegalEntity
, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, 'Websure' AS SourceSystem
, br.voucher_reference AS PLCY_NBR, TRANSACTIONICP, CommissionICP, FetICP, ReportingAmount_3, ReportingAmount_4, GeneralDesc, 'N/A' AS AUDIT_NBR
, CAST(900524 AS VARCHAR(26)) COLLATE DATABASE_DEFAULT + '_' 
+ CAST(DENSE_RANK() OVER ( ORDER BY Period, TransactionDate, ConversionCode, ConversionRate
, LegalEntity, SubjectToPooling, SubjectToICP, L01, L02, L03, L04, L05, L06, L07
, L08, L09, L10, GeneralDesc, GD9, GD8, DateAdded, TRANSACTIONICP, CommissionICP, FetICP, SubjectToICPAssumption ) AS VARCHAR(25)) COLLATE DATABASE_DEFAULT
 + '_' + LegalEntity  COLLATE DATABASE_DEFAULT + '_' + right(Period,2)  COLLATE DATABASE_DEFAULT AS AT_RECON_ID
, GD9 , GD8, '2017' AS RecordDesc
FROM #BankResults br
JOIN #PaymentRefsWithDiffs dif
ON br.voucher_reference = dif.voucher_reference
WHERE OtherAmount2017 != 0


--next step is to add our 2017 amounts into a new table which has our existing august data, our 2017 values will go in as August also, and use that fx rate for the usd values
--update the 2017 records so that the usd amounts have the as calculated using the latest fx rate.

--so take an August bank entry and use that as the base for the 2017 records (and if we don't have an August entry?)


--SELECT * FROM EDW_PREPROD.dbo.LOOKUP_FX_RATES
--2018/08

--UPDATE atr
--SET Amount = CAST((atr.OtherAmount * fx.ExchangeRate) AS decimal(15, 3))
----SELECT --(SUBSTRING(atr.Period, 1,4) + '/' + SUBSTRING(atr.Period, 6, 2))
----Policy_Number
----, amount = CAST((atr.OtherAmount * fx.ExchangeRate) AS decimal(15, 3))
----, atr.OtherAmount
----, atr.ConversionCode, fx.CurrencyCode, fx.ExchangeRate
--FROM #ATResults atr
--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx
--ON (SUBSTRING(atr.Period, 1,4) + '/' + SUBSTRING(atr.Period, 6, 2)) = fx.JoinMonth
--AND atr.ConversionCode = fx.CurrencyCode COLLATE DATABASE_DEFAULT
--WHERE atr.RecordDesc = '2017'


DECLARE @TotalBankUSDValue DECIMAL(15,3) = 0
DECLARE @TotalRecvUSDValue DECIMAL(15,3) = 0
DECLARE @TotalFXRateDiffUSDValue DECIMAL(15,3) = 0

SELECT @TotalBankUSDValue = SUM(Amount) FROM #ATResults WHERE AccountCode = '10803'  -- total USD bank value
--SELECT @TotalBankUSDValue = SUM(Amount) FROM #ATResults WHERE AccountCode != '14001'  -- total USD bank value
SELECT @TotalRecvUSDValue = SUM(Amount) FROM #ATResults WHERE AccountCode != '10803'  -- total USD recv value

--SELECT @TotalBankUSDValue
--SELECT @TotalRecvUSDValue

--SELECT @TotalFXRateDiffUSDValue = @TotalBankUSDValue + @TotalRecvUSDValue
SELECT @TotalFXRateDiffUSDValue = ABS(@TotalBankUSDValue + @TotalRecvUSDValue)

--SELECT @TotalFXRateDiffUSDValue

DECLARE @TransactionDate VARCHAR(25) = ''

SELECT @TransactionDate = CONVERT(VARCHAR(8), @period, 112) 

--SELECT @TransactionDate

--DELETE FROM #ATResults WHERE AccountCode = 70301


--insert fx diff account record
INSERT INTO #ATResults (AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, OtherAmount
, JournalType, JournalSource, TransactionReference, Description, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DateAdded, SourceSystem
, Policy_Number, ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR
, AT_RECON_ID
, GD9, GD8, RecordDesc)

SELECT 900524 AS AccountingTreatmentID, Period, 70301 AS AccountCode, @TransactionDate AS TransactionDate
, @TotalFXRateDiffUSDValue AS Amount, 'X' AS DebitCredit, ConversionCode, 0 AS OtherAmount
, 'FEED' AS JournalType, 'CASHR' AS JournalSource, 'AR' AS TransactionReference, 'ACCOUNT RECEIVABLE - WEBSURE' AS DESCRIPTION, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, GETDATE() AS DateAdded, 'Websure' AS SourceSystem
, 'Unknown' AS PLCY_NBR, ICPPercentage, CommissionICPPercent, FETICPPercent
, SUM(ReportingAmount_3) AS ReportingAmount_3, SUM(ReportingAmount_4) AS ReportingAmount_4
, GeneralDesc, 'N/A' AS AUDIT_NBR

, CAST(900524 AS VARCHAR(26)) COLLATE DATABASE_DEFAULT + '_' 
+ CAST(DENSE_RANK() OVER ( ORDER BY Period, ConversionCode
, LegalEntity, SubjectToPooling, SubjectToICP, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10
, GeneralDesc, GD9, GD8, ICPPercentage, CommissionICPPercent, FETICPPercent, SubjectToICPAssumption ) AS VARCHAR(25)) COLLATE DATABASE_DEFAULT
 + '_' + LegalEntity  COLLATE DATABASE_DEFAULT + '_' + right(Period,2)  COLLATE DATABASE_DEFAULT AS AT_RECON_ID
, GD9 , GD8, 'FX Rate Diff' AS RecordDesc
FROM #ATResults
WHERE AccountCode != '14001'
GROUP BY Period, ConversionCode, LegalEntity
, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption
, ICPPercentage, CommissionICPPercent, FETICPPercent, GeneralDesc, GD9 , GD8

--UPDATE #ATResults SET Amount = Amount * -1 WHERE AccountCode = 70301

-----------------------------------------------------------
---  FINAL SELECT                                      ----
-----------------------------------------------------------

 INSERT INTO at.SubLedger_Details
              ( AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                Amount ,
                DebitCredit ,
                ConversionCode ,
                ConversionRate ,
                OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                Description ,
                LegalEntity ,
                L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                --DueDate ,
                DateAdded ,
               -- CATA_LOB ,
                SourceSystem ,
                Policy_Number ,
               -- PaymentMethod ,
                ICPPercentage ,
                CommissionICPPercent ,
                FETICPPercent ,
                ReportingAmount_3 ,
                ReportingAmount_4 ,
                GeneralDesc ,			   
                AUDIT_NBR ,
                AT_RECON_ID ,
                GD9,GD8
              )
	   SELECT  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                
                 SUM(sub.amount)
                  AS Amount , CASE
           WHEN SUM(sub.Amount) > 0 THEN
               'D'
           WHEN SUM(sub.Amount) = 0 THEN
               CASE
                   WHEN SUM(sub.OtherAmount) > 0 THEN
                       'D'
                   WHEN SUM(sub.OtherAmount) = 0 THEN
                       CASE
                           WHEN SUM(ReportingAmount_3) > 0 THEN
                               'D'
                           WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                               CASE
                                   WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                       'D'
                                   ELSE
                                       'C'
                               END
                           ELSE
                               'C'
                       END
                   ELSE
                       'C'
               END
           ELSE
               'C'
       END AS DebitCredit ,  ConversionCode AS ConversionCode ,
                NULL AS ConversionRate ,
                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.Policy_Number ,
                sub.ICPPercentage ,
                sub.CommissionICPPercent ,
                sub.FETICPPercent ,
                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L_01 , L_02 , L_03 , L_04 , L_05 , L_06 , L_07 , L_08 , L_09 , L_10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.ICPPercentage, sub.CommissionICPPercent, sub.FETICPPercent,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
        FROM #ATResults sub 
        GROUP BY AccountingTreatmentID ,
                Period ,
                AccountCode,
                TransactionReference ,
                TransactionDate ,
                DebitCredit , 
                ConversionCode ,
                ConversionRate ,
                JournalType ,
                JournalSource ,
                [DESCRIPTION] ,
                LegalEntity ,
                SubjectToPooling ,
                SubjectToICP ,
                SourceSystem ,
                sub.L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                GeneralDesc ,
                sub.GD9 ,
                sub.AUDIT_NBR ,
                sub.Policy_Number ,
                sub.ICPPercentage ,
                sub.CommissionICPPercent ,
                sub.FETICPPercent ,                
                SubjectToICPAssumption,
				 sub.dateadded, sub.GD8  HAVING  SUM(sub.Amount) <> 0;


	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=@SrcSystem

END TRY

BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='Websure'
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH







