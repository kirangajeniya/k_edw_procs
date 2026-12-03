-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_tds_account



CREATE PROCEDURE [premium_sg].[usp_load_tds_account] (@period DATETIME = NULL)
AS
    SET NOCOUNT ON;

    DECLARE
		@vs_process_name			VARCHAR(100) ,
        @vn_last_processed_event_id	BIGINT ,
        @vn_max_event_id			BIGINT ,
        @vdt_process_start_datetime	DATETIME ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed			BIGINT ,
        @vdt_data_datetime			DATETIME ,
        @vs_user_message			VARCHAR(8000) ,
        @vn_error					INT ,
        @vn_error_severity			INT ,
        @vn_error_state				INT ,
        @vs_object_name				VARCHAR(50),
		@post_acq_date				DATE

    SET @vn_error					= 0;
    SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed			= 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
	SET @post_acq_date				= '2015-04-01'

    BEGIN TRY
	/* ************Clean up staging table*********** */
	TRUNCATE TABLE EDW_Staging.premium_sg.TDS_Account ;

    BEGIN TRANSACTION;
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM SINGAPORE';

		/* ************Get or Set start end dates of the current period*********** */
		DECLARE @currentperiod DATETIME ;
		SELECT TOP 1 @currentperiod = current_partition_date FROM EDW_PREPROD.dbo.partition_manager
		SET @period = ISNULL(@period,@currentperiod)

		DECLARE	@startdate	DATE,
				@enddate	DATE
		SELECT	@startdate	= CONVERT(DATE,pap.accounting_period_close_date + 1) ,
				@enddate	= CONVERT(DATE,ap.accounting_period_close_date)
		FROM	EDW_PREPROD.dbo.accounting_periods				AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods	AS pap	ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
		WHERE	ap.accounting_period_date = @period ;


		/* ************stage all cash elements*********** */
		IF OBJECT_ID('tempdb.dbo.#cash_elements') IS NOT NULL
		DROP TABLE #cash_elements;

		SELECT	DISTINCT
				sg.itmdes	AS tgroup,
				s.itmdes + IIF(a.trnty1 IN ('Y','Z') AND a.acno = '' AND (cl.claim IS NOT NULL OR a.recno = 'VARIOUS'), '_Claim','') AS ttype,
				--s.itmdes	AS ttype,
				a.trangp,
				a.trnty1,
				a.docno,
				a.acno,
				a.trndat,
				a.entdat,
				CASE WHEN a.trangp = '2'		THEN 'CLM'
					 WHEN a.trangp IN ('3','4') THEN 'CSH'
					 ELSE 'UW'
				END			AS CashTransactionType,
				a.ac1,
				a.ac2,
				a.ref,
				a.policy,
				CAST(a.rencnt AS VARCHAR(3))		AS rencnt,
				CAST(a.endcnt AS VARCHAR(3))		AS endcnt,
				NULLIF(a.class,'')					AS class,
				NULLIF(NULLIF(a.prfcde,''),'NA')	AS prfcde ,
				--IIF(x.acccod IN ('SR','SC','TR','TC','ER'),'0','1') AS gross_ri,
				CASE WHEN SUBSTRING(ISNULL(a.acno,'-9999'),5,2) IN ('AR','BR','ER','LR','SR','TR') THEN '0' ELSE '1' END AS gross_ri,
				'' AS TransRef2,
				cl.claim,
				CASE WHEN SUBSTRING(ISNULL(x.acno,0),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(DAY,60,a.trndat) 
					 ELSE DATEADD(DAY,90,a.trndat) END AS SettlementDueDate
		INTO	#cash_elements
		FROM	AW_SRC.premium_singapore.acm001				AS a
				LEFT JOIN AW_SRC.premium_singapore.sym100	AS s	ON s.itmcod = a.trnty1	AND s.tabcod = 'U002'
				LEFT JOIN AW_SRC.premium_singapore.sym100	AS sg	ON sg.itmcod = a.trangp	AND sg.tabcod = 'U003'
				LEFT JOIN AW_SRC.premium_singapore.xmm600 AS x ON x.acno = a.acno
				LEFT JOIN AW_SRC.premium_singapore.clm100 cl ON cl.claim = a.recno
		WHERE	a.trndat BETWEEN @startdate AND @enddate
				AND ISNULL(a.ac1,'') != ''
				AND ISNULL(a.ac2,'') != ''

		CREATE INDEX IX_docno_trnty1 ON #cash_elements(docno,trnty1);


		/* ************stage Receipts & Payments*********** */
		--Bank Transactions
		--Each Transactions may match to multiple C,D notes

		INSERT	INTO EDW_Staging.premium_sg.TDS_Account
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
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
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
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
		SELECT
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri						AS GrossRICode ,
				ISNULL('PSG'+g.sun6_AccountCode,'-9999') AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,

				CAST(0 AS money)				AS TotAllocAmtOrig ,
				CAST(0 AS money)				AS TotAllocAmtUSD ,

				CAST(a.netamt AS MONEY)			AS ClosedAmountOrig ,
				CAST(CASE WHEN g.CurrencyCode = 'USD' THEN -a.amt1
						  ELSE a.netamt * IIF(cm.CurrencyCode = 'USD',1,fx.ExchangeRate) END  AS MONEY) AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype,30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'SINGAST'						AS TransactionBranchCode ,
				'-9999'							AS TransactionBrokerCode ,
				'AWSP'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				'-9999'							AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno			AS Transref1 ,
				TransRef2						AS Transref2 ,
				ce.CashTransactionType			AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				''								AS transaction_reference ,
				1								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,

				'SGD'							AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'SGD' THEN  1 ELSE a.netloc/a.netamt END ) AS reporting_currency_rate_1,

				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_elements					AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = ce.ac1 AND g.source_key = @source_key
		WHERE	ce.tgroup IN ('Payments','Receipts');


		/* ************stage Adjustments*********** */
		--FX differences 70301
		INSERT	INTO EDW_Staging.premium_sg.TDS_Account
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
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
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
				TransactionLineOfBusinessCode ,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)

		SELECT
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri						AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)				AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)				AS TotAllocAmtUSD ,
				-CAST(0.01 * iif(a.amtl2 < 0,-1,1) AS MONEY)					AS ClosedAmountOrig ,
				-CAST(0.01 * iif(a.amtl2 < 0,-1,1) AS MONEY)					AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype,30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'SINGAST'						AS TransactionBranchCode ,
				'-9999'							AS TransactionBrokerCode ,
				'AWSP'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'							AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2						AS Transref2 ,
				'CSH'							AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD',1,fx.ExchangeRate)					AS ExchangeRate ,
				''								AS transaction_reference ,
				2								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,

				'SGD'							AS reporting_currency_code_1,
				(ABS(a.amtl2)/0.01)				AS reporting_currency_rate_1,
				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'SGD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = ce.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Adjustments'
				AND g.Sun6_AccountCode = '70301'

		UNION ALL

		--Write off transactions, 61601
		SELECT
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri						AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)				AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)				AS TotAllocAmtUSD ,
				-CAST(a.amtl2 AS MONEY)	AS ClosedAmountOrig ,
				-CAST(a.amtl2 * IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate) AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype,30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'SINGAST'						AS TransactionBranchCode ,
				'-9999'							AS TransactionBrokerCode ,
				'AWSP'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'							AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2						AS Transref2 ,
				'CSH'							AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				''								AS transaction_reference ,
				3								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,

				'SGD'							AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'SGD' THEN 1 ELSE IIF(cm.CurrencyCode = 'USD',1,fx.ExchangeRate)/fxs.ExchangeRate END) AS reporting_currency_rate_1,
				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'SGD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = ce.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Adjustments'
				AND g.Sun6_AccountCode != '70301'

		UNION ALL

		/* ************stage Miscellaneous*********** */
		--Account code 52008,52009,52020
		SELECT
				'-9999'										AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				cm.CurrencyCode								AS OrigCurrencyCode ,
				ce.gross_ri								AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)							AS TotAllocAmtUSD ,
				CAST(-a.amt2 AS MONEY)						AS ClosedAmountOrig ,
				CAST(-a.amt2 * IIF(cm.CurrencyCode = 'USD',1,fx.ExchangeRate) AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate						AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(ce.ttype,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2									AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				''											AS transaction_reference ,
				4											AS loaded_by_subquery ,
				ce.docno									AS voucher_reference ,

				'SGD'										AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'SGD' THEN  1 ELSE IIF(cm.CurrencyCode = 'USD',1,fx.ExchangeRate)/fxs.ExchangeRate END) AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'SGD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = ce.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Miscellaneous'
				AND a.amt2 != 0.00
				AND g.sun6_AccountCode NOT IN ('16702','26418') --//exclude GST

		UNION ALL

		--Miscellaneous GST, 16702
		SELECT
				'-9999'										AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				cm.CurrencyCode								AS OrigCurrencyCode ,
				ce.gross_ri									AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)							AS TotAllocAmtUSD ,
				CAST(-a.amt3 AS MONEY)						AS ClosedAmountOrig ,
				CAST(-a.amt3 * fx.ExchangeRate AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate						AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(ce.ttype,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2									AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				fx.ExchangeRate								AS ExchangeRate ,
				''											AS transaction_reference ,
				5											AS loaded_by_subquery ,
				ce.docno									AS voucher_reference ,

				'SGD'										AS reporting_currency_code_1,
				--(netloc/netamt)								AS reporting_currency_rate_1,
				(CASE WHEN cm.CurrencyCode = 'SGD' THEN  1 ELSE (netloc/netamt) END) AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'SGD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = a.ac3 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Miscellaneous'
				AND a.amt3 != 0.00

		UNION ALL

		--Account code 26418
		SELECT
				'-9999'										AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				cm.CurrencyCode										AS OrigCurrencyCode ,
				ce.gross_ri									AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)	AS TotAllocAmtUSD ,
				CAST(-a.amt2 AS MONEY)						AS ClosedAmountOrig ,
				CAST(-a.amt2 * fx.ExchangeRate AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate						AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(ce.ttype,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2									AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				fx.ExchangeRate								AS ExchangeRate ,
				''											AS transaction_reference ,
				7											AS loaded_by_subquery ,
				ce.docno									AS voucher_reference ,

				'SGD'										AS reporting_currency_code_1,
				--(netloc/netamt)								AS reporting_currency_rate_1,
				(CASE WHEN cm.CurrencyCode = 'SGD' THEN  1 ELSE (netloc/netamt) END) AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = ce.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Miscellaneous'
				AND a.amt2 != 0.00
				AND g.sun6_AccountCode = '26418'


		/*
		-- the below approach was superseded by sourcing the data from RSDU (GSA,GBD)
		--Code added for GST 26404 cases where prem_t is 0 and prem_g has value
				SELECT
				CASE
					WHEN ISNULL(ce.policy,'') = '' OR ISNULL(ce.rencnt,'') = '' OR ISNULL(a.class,'') = '' OR ISNULL(a.prfcde,'') = ''
					THEN '-9999'
					ELSE ce.policy +'_'+ CAST(ce.rencnt AS VARCHAR(10)) +'_'+ a.class +'_'+ a.prfcde
				END											AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				cm.CurrencyCode								AS OrigCurrencyCode ,
				'1'									AS GrossRICode ,
				'PSG26404'									AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)							AS TotAllocAmtUSD ,
				CAST (a.prem_g AS MONEY )											AS ClosedAmountOrig ,
				CAST  (  a.prem_g  * fx.ExchangeRate  AS MONEY)	AS ClosedAmountUSD ,
				ce.trndat									AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(s.itmdes,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				a.trnty1 + '_' + a.docno + '_' + a.acno		AS Transref1 ,
				''											AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				fx.ExchangeRate 							AS ExchangeRate ,
				LEFT(a.ref,200)								AS transaction_reference ,
				11											AS loaded_by_subquery ,
				a.docno										AS voucher_reference ,
				'SGD'										AS reporting_currency_code_1,
				ce.curate									AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	AW_SRC.premium_singapore.uwm100			AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno1 AND a.docno = ce.docno1 AND a.trnty1 = ce.trty11
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = ce.curbil
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				--LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = a.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND a.class=lob.SectionCode
				LEFT JOIN AW_SRC.premium_singapore.sym100	AS s	ON s.itmcod = a.trnty1	AND s.tabcod = 'U002'
		WHERE	ce.trndat BETWEEN @startdate AND @enddate
				AND ce.prem_g != 0.00 AND ce.prem_t = 0
				AND ISNULL(ce.deleted_flag,0) = 0
				AND ce.releas=1

		UNION ALL

		--Commision
				SELECT
				CASE
					WHEN ISNULL(ce.policy,'') = '' OR ISNULL(ce.rencnt,'') = '' OR ISNULL(a.class,'') = '' OR ISNULL(a.prfcde,'') = ''
					THEN '-9999'
					ELSE ce.policy +'_'+ CAST(ce.rencnt AS VARCHAR(10)) +'_'+ a.class +'_'+ a.prfcde
				END											AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				cm.CurrencyCode								AS OrigCurrencyCode ,
				'1'									AS GrossRICode ,
				'PSG16702'									AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)							AS TotAllocAmtUSD ,
				CAST (( ce.com1_g +ce.com4_g	+ce.com4_g ) AS MONEY )											AS ClosedAmountOrig ,
				CAST  (  ( ce.com1_g +ce.com4_g	+ce.com4_g )  * fx.ExchangeRate  AS MONEY)	AS ClosedAmountUSD ,
				ce.trndat									AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(s.itmdes,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				a.trnty1 + '_' + a.docno + '_' + a.acno		AS Transref1 ,
				''											AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				fx.ExchangeRate 							AS ExchangeRate ,
				LEFT(a.ref,200)								AS transaction_reference ,
				10											AS loaded_by_subquery ,
				a.docno										AS voucher_reference ,
				'SGD'										AS reporting_currency_code_1,
				ce.curate									AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	AW_SRC.premium_singapore.uwm100			AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno1 AND a.docno = ce.docno1 AND a.trnty1 = ce.trty11
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = ce.curbil
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				--LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = a.ac2 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND a.class=lob.SectionCode
				LEFT JOIN AW_SRC.premium_singapore.sym100	AS s	ON s.itmcod = a.trnty1	AND s.tabcod = 'U002'
		WHERE	ce.trndat BETWEEN @startdate AND @enddate
				AND ce.prem_g != 0.00 AND ce.prem_t = 0
				AND ( ce.com1_g +ce.com4_g	+ce.com3_g ) <> 0
				AND ISNULL(ce.deleted_flag,0) = 0
				AND ce.releas=1
		*/

		/* ************stage Claims*********** */
		INSERT	INTO EDW_Staging.premium_sg.TDS_Account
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
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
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
				TransactionLineOfBusinessCode ,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)


		--Account Codes 16702 & 26404, Claims GST
		--Exclude GSTREC,GSTREOF
		SELECT
				CASE
					WHEN ISNULL(ce.policy,'') = '' OR ISNULL(ce.rencnt,'') = '' OR ISNULL(ce.class,'') = '' OR ISNULL(ce.prfcde,'') = ''
					THEN '-9999'
					ELSE ce.policy +'_'+ ce.rencnt +'_'+ ce.class +'_'+ ce.prfcde
				END											AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				IIF(g.Sun6_AccountCode='16715',cm.CurrencyCode,'SGD')				AS OrigCurrencyCode ,
				ce.gross_ri								AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)							AS TotAllocAmtUSD ,
				CAST(IIF(g.Sun6_AccountCode='16715',-amt1, -a.amtl1) AS MONEY)											AS ClosedAmountOrig ,
				CAST(IIF(g.Sun6_AccountCode='16715',-amt1 * fxa.ExchangeRate, -a.amtl1 * fx.ExchangeRate ) AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate						AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(ce.ttype,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2									AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				IIF(g.Sun6_AccountCode='16715',fxa.ExchangeRate,fx.ExchangeRate )										AS ExchangeRate ,
				''											AS transaction_reference ,
				6											AS loaded_by_subquery ,
				ce.docno									AS voucher_reference ,

				'SGD'										AS reporting_currency_code_1,
				IIF(g.Sun6_AccountCode='16715', a.amtl1/amt1 , 1) AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = 'SGD' COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxa	ON fxa.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fxa.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = a.ac1 AND g.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = @source_key AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Claims'
				AND a.amtl1 != 0.00
				AND g.Sun6_AccountCode != '14001'
				AND a.acno NOT IN ('GSTREC','GSTREOF','GSTPAY')
				--AND g.sun6_AccountCode IN ('16702','26404','16715') AND ce.trnty1 IN ('X','W')

		UNION ALL


		--Account Code 23001, Insurance Payables
		SELECT
				'-9999'										AS PolicySectionDetailCode,
				'-9999'										AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)						AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')		AS Time_AccountingDate ,
				d.kalido_join_date							AS Time_ReportingDate ,
				d.kalido_join_date							AS Time_EntryDate ,
				'1900M01D01'								AS Time_AccountedFromDate ,
				'1900M01D01'								AS Time_AccountedToDate ,
				ap2.kalido_join_date						AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)				AS Time_GeniusTransactionDate ,
				'-9999'										AS Participant_MinorParticipantCode ,
				'1'											AS JournalTypeCode ,
				'CSH'										AS TransactionTypeCode ,
				'SGD'										AS OrigCurrencyCode ,
				ce.gross_ri								AS GrossRICode ,
				ISNULL('PSG'+ g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL										AS [SettlementExchangeDifferenceUSD] ,
				CAST(0 AS MONEY)							AS TotAllocAmtOrig ,
				CAST(0 AS MONEY)	AS TotAllocAmtUSD ,
				CAST(-a.amtl3 AS MONEY)						AS ClosedAmountOrig ,
				CAST(-a.amtl3 * fx.ExchangeRate AS MONEY)	AS ClosedAmountUSD ,
				ce.SettlementDueDate						AS SettlementDueDate ,
				'Q'											AS Trans_Origin ,
				'-9999'										AS PayeeCode ,
				LEFT(ce.ttype,30)							AS TransDesc ,
				'2'											AS AllocationStatus ,
				'SINGAST'									AS TransactionBranchCode ,
				'-9999'										AS TransactionBrokerCode ,
				'AWSP'										AS TransactionInsuredCode ,
				'-9999'										AS TransactionAssuredCode ,
				ISNULL(lob.EDWSectionCode,'-9999')			AS TransactionLineOfBusinessCode ,
				'-9999'										AS NarrativeGroupCode ,
				ce.trnty1 + '_' + ce.docno + '_' + ce.acno	AS Transref1 ,
				TransRef2									AS Transref2 ,
				'CSH'										AS CashTransactionType ,
				@source_key									AS source_key ,
				fx.ExchangeRate								AS ExchangeRate ,
				''											AS transaction_reference ,
				8											AS loaded_by_subquery ,
				ce.docno									AS voucher_reference ,

				'SGD'										AS reporting_currency_code_1,
				1											AS reporting_currency_rate_1,
				NULL										AS reporting_currency_code_2,
				NULL										AS reporting_currency_rate_2
		FROM	#cash_elements											AS ce
				INNER JOIN AW_SRC.premium_singapore.acm001				AS a	ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = a.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = 'SGD' COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g	ON g.Premium_AccountCode = a.ac3 AND g.source_key = 5
				LEFT JOIN DM_DataStandard.premium.map_premium_lob		AS lob	ON lob.source_key = 5 AND ce.class=lob.SectionCode
		WHERE	ce.tgroup = 'Premium & Commission'
				AND a.amtl3 != 0.00
				AND g.sun6_AccountCode = '23001';


		/* ************Matched Receipts and Payments  ************
		1.Matched against Cr.Dr note of PRM
		2.Matched against Cr.Dr note of CLM
		******************************************************** */
		INSERT	INTO EDW_Staging.premium_sg.TDS_Account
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
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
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
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
SELECT	
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,d.sql_date) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,d.sql_date) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'2' AS JournalTypeCode ,
		'JNL' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		CASE WHEN SUBSTRING(dt.acno,5,2) IN ('AR','BR','ER','LR','SR','TR') THEN '0' ELSE '1' END AS GrossRICode ,
		ISNULL('PSG' + g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST( 0 AS MONEY) AS TotAllocAmtOrig ,
		CAST( 0 AS MONEY) AS TotAllocAmtUSD ,
		CAST( dt.netamt AS MONEY) AS ClosedAmountOrig ,
		CAST( dt.netamt * IIF(fx.CurrencyCode='USD',1.000, fx.ExchangeRate) AS MONEY) AS ClosedAmountUSD ,
		dtm.trndat AS SettlementDueDate ,
		'-9999' AS Trans_Origin ,
		'-9999' AS PayeeCode ,
		LEFT('Match_' + cd_grp.itmdes,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'SINGAST' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWSP' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		dt.ctrty1 + '_' + dt.cdocno + '_' + dt.acno AS Transref1 ,
		dt.trnty1 + '_' +dt.docno +'_' + dt.acno AS Transref2 ,
		'CSH' AS CashTransactionType ,
		5 AS source_key ,
		fx.ExchangeRate AS ExchangeRate,
		CAST(dt.recseq AS VARCHAR) + CASE WHEN dtm.trnty1 IN ('M','O','R','T','P','U') AND dtm.instot > 1 THEN '_'+CAST(dtm.insno AS VARCHAR(3)) ELSE '' END   AS transaction_reference ,
		9 AS loaded_by_subquery,
		dt.cjono voucher_reference,
		'SGD' AS reporting_currency_code_1,
		CASE WHEN fx.CurrencyCode = 'SGD' THEN 1.0000 ELSE dt.netloc/dt.netamt END AS reporting_currency_rate_1,
		NULL AS reporting_currency_code_2,
		NULL AS reporting_currency_rate_2
FROM	AW_SRC.premium_singapore.acd001 dt
		--INNER JOIN AW_SRC.premium_singapore.acd001 m_pr ON m_pr.cdocno = dt.docno AND m_pr.cjono = dt.cjono AND m_pr.ctrty1 = dt.trnty1 AND m_pr.acno = dt.acno
		INNER JOIN AW_SRC.premium_singapore.acm001 dtm ON dtm.docno = dt.docno AND dtm.trnty1 = dt.trnty1 AND dtm.acno = dt.acno

		LEFT JOIN AW_SRC.premium_singapore.acm001 m_prm ON m_prm.docno = dt.cdocno AND m_prm.trnty1 = dt.ctrty1 AND m_prm.acno = dt.acno
		LEFT JOIN AW_SRC.premium_singapore.sym100 cd_grp ON cd_grp.tabcod = 'U003' AND cd_grp.itmcod=dtm.trangp
		LEFT JOIN AW_SRC.premium_singapore.sym100 cd_trn ON cd_trn.tabcod = 'U002' AND cd_trn.itmcod=dtm.trnty1

		INNER JOIN etl.dbo.day d ON d.sql_date = dt.entdat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = dtm.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = m_prm.ac1 AND g.source_key = 5
WHERE	dt.entdat BETWEEN @startdate AND @enddate 
		AND dt.netamt != 0
		--AND cd_grp.itmdes <> 'Adjustments'
		
-- =============================================
-- Insert settlement diff rates
-- =============================================

INSERT	INTO EDW_Staging.premium_sg.TDS_Account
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
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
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
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
SELECT	
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,d.sql_date) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,d.sql_date) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'2' AS JournalTypeCode ,
		'JNL' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		CASE WHEN SUBSTRING(dt.acno,5,2) IN ('AR','BR','ER','LR','SR','TR') THEN '0' ELSE '1' END AS GrossRICode ,
		ISNULL('PSG' + g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST( 0 AS MONEY) AS TotAllocAmtOrig ,
		CAST( 0 AS MONEY) AS TotAllocAmtUSD ,
		0.01   AS ClosedAmountOrig ,
		0.01 AS ClosedAmountUSD ,
		dtm.trndat AS SettlementDueDate ,
		'-9999' AS Trans_Origin ,  
		'-9999' AS PayeeCode ,
		LEFT('Match_' + cd_grp.itmdes,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'SINGAST' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWSP' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		'FX GAIN/LOSS ADJ' AS Transref1 ,
		dt.trnty1 + '_' +dt.docno +'_' + dt.acno AS Transref2 ,
		'CSH' AS CashTransactionType ,
		5 AS source_key ,
		fx.ExchangeRate AS ExchangeRate,
		CAST(dt.recseq AS VARCHAR) + CASE WHEN dtm.trnty1 IN ('M','O','R','T','P','U') AND dtm.instot > 1 THEN '_'+CAST(dtm.insno AS VARCHAR(3)) ELSE '' END   AS transaction_reference ,
		9 AS loaded_by_subquery,
		dt.cjono voucher_reference,
		'SGD' AS reporting_currency_code_1,
		CASE WHEN fx.CurrencyCode = 'SGD' THEN 1.0000 ELSE dt.netloc*100 END AS reporting_currency_rate_1,
		NULL AS reporting_currency_code_2,
		NULL AS reporting_currency_rate_2
FROM	AW_SRC.premium_singapore.acd001 dt
		INNER JOIN AW_SRC.premium_singapore.acm001 dtm ON dtm.docno = dt.docno AND dtm.trnty1 = dt.trnty1 AND dtm.acno = dt.acno
		
		LEFT JOIN AW_SRC.premium_singapore.acm001 m_prm ON m_prm.docno = dt.cdocno AND m_prm.trnty1 = dt.ctrty1 AND m_prm.acno = dt.acno
		LEFT JOIN AW_SRC.premium_singapore.sym100 cd_grp ON cd_grp.tabcod = 'U003' AND cd_grp.itmcod=dtm.trangp
		LEFT JOIN AW_SRC.premium_singapore.sym100 cd_trn ON cd_trn.tabcod = 'U002' AND cd_trn.itmcod=dtm.trnty1
		INNER JOIN etl.dbo.day d ON d.sql_date = dt.entdat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = dtm.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'SGD' AND fxs.JoinMonth = ap2.accounting_period_code
		
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = m_prm.ac1 AND g.source_key = 5
WHERE	dt.entdat BETWEEN @startdate AND @enddate 
		AND dt.netamt = 0 
		AND dt.netloc <> 0
		--AND (dt.trnty1  NOT  IN ('A','B') OR (dt.trnty1  IN ('A','B') AND CASE WHEN SUBSTRING(dt.acno,5,2) IN ('AR','BR','ER','LR','SR','TR') THEN '0' ELSE '1' END = '0'))

--Gross Premiums
--Update installment cases TRANS_REF2 values with master installment's reference
;
WITH	gross_installments
AS
(
SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2,
		a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref1
FROM    AW_SRC.premium_singapore.acm001 AS a
        INNER JOIN AW_SRC.premium_singapore.acm001 AS am ON am.trnty1 IN ('M','O','R','T') 
		AND am.policy = a.policy AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1
WHERE   a.trndat>= @post_acq_date
        AND a.trnty1 IN ('M','O','R','T')
        AND a.instot > 1
        AND a.insno > 1
)
UPDATE	stg
SET		stg.TransactionRef2 = prem.trans_ref2
FROM	EDW_Staging.premium_sg.tds_account AS stg
		INNER JOIN gross_installments AS prem ON stg.TransactionRef2 = prem.trans_ref1  COLLATE DATABASE_DEFAULT
WHERE	stg.source_key = @source_key		
		AND stg.TransDesc = 'Match_Premium & Commission'
		AND stg.JournalTypeCode = 2

--Ceded Premiums
--Update installment cases TRANS_REF2 values with master installment's reference
;
WITH	ceded_installments
AS
(
SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2,
		a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref1
FROM    AW_SRC.premium_singapore.acm001 AS a
        INNER JOIN AW_SRC.premium_singapore.acm001 AS am ON am.trnty1 IN ('P','U') AND am.policy = a.policy AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1
WHERE    a.trndat>= @post_acq_date
        AND a.trnty1 IN ('P','U')
        AND a.instot > 1
        AND a.insno > 1
)
UPDATE	stg
SET     stg.TransactionRef2 = prem.trans_ref2
FROM	EDW_Staging.premium_sg.tds_account AS stg
		INNER join ceded_installments AS prem	ON stg.TransactionRef2 = prem.trans_ref1  COLLATE DATABASE_DEFAULT
WHERE	stg.source_key = @source_key		
		AND stg.TransDesc = 'Match_Premium & Commission'
		AND stg.JournalTypeCode = 2


		/* ************fill bad policy numbers********** */
		/*UPDATE	ta
		SET		ta.PolicySectionDetailCode = ISNULL(ISNULL(cm1.policy + '_' + CAST(cm1.rencnt AS VARCHAR(3)) , cm2.policy + '_' + CAST(cm2.rencnt AS VARCHAR(3)) ) ,'-9999')
		FROM	EDW_Staging.premium_sg.tds_account			AS ta
				LEFT JOIN AW_SRC.premium_singapore.clm130	AS c	ON c.docno = SUBSTRING(ta.TransactionRef1,1,7) AND c.trnty1 = RIGHT(ta.TransactionRef1,1)
				LEFT JOIN AW_SRC.premium_singapore.clm301	AS cc	ON cc.orgdoc = SUBSTRING(ta.TransactionRef1,1,7) AND cc.orgtrn = RIGHT(ta.TransactionRef1,1)
				LEFT JOIN AW_SRC.premium_singapore.clm100	AS cm1	ON cm1.claim = c.claim
				LEFT JOIN AW_SRC.premium_singapore.clm100	AS cm2	ON cm2.claim = cc.claim
		WHERE	ta.TransactionTypeCode = 'CLM'
				AND ta.loaded_by_subquery = 5;*/


		/* ************Update Codes*********** */
		UPDATE	EDW_Staging.premium_sg.TDS_Account
		SET		BankCode			= CASE WHEN CashTransactionType != 'CSH' THEN '-9999'	ELSE Bankcode END  ,
				BankName			= CASE WHEN CashTransactionType != 'CSH' THEN 'Uncoded'	ELSE Bankcode END ,
				Payment_type		= '-9999',
				TransactionASLOB	= '-9999',
				TransactionLineOfBusinessCode = ISNULL(TransactionLineOfBusinessCode,'-9999'),
				PreAllocationGroup	= '-9999',
				EntryUserCode		= '-9999';


		UPDATE  EDW_Staging.premium_sg.TDS_Account
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(PolicySectionDetailCode,
											AccountMaster,
											TransactionRef1,
											TransactionRef2,
											JournalTypeCode,
											Time_AccountingPeriod,
											CAST(ClosedAmountOrig AS VARCHAR(15)),
											CAST(source_key AS VARCHAR(1)),
											transaction_reference
											)) AS VARCHAR(20)),
				Concatenated_Unique_Identifier = CAST(CONCAT(PolicySectionDetailCode,'_',
											AccountMaster,'_',
											TransactionRef1,'_',
											TransactionRef2,'_',
											JournalTypeCode,'_',
											Time_AccountingPeriod,'_',
											CAST(ClosedAmountOrig AS VARCHAR(15)),'_',
											CAST(source_key AS VARCHAR(1)),'_',
											CAST(transaction_reference AS VARCHAR(20))
											)	AS VARCHAR(200))
        WHERE   source_key = @source_key;

		
		/*********** Excluding Pre-acquisition write offs ***********/	
		IF OBJECT_ID('tempdb.dbo.#preacquisition_writeoffs') IS NOT NULL
		DROP TABLE #preacquisition_writeoffs;

		SELECT	DISTINCT
				CONCAT(wa.ctrty1,'_',wa.cdocno,'_',wa.acno) AS trans_ref
		INTO	#preacquisition_writeoffs
		FROM	AW_SRC.premium_singapore.acd001 AS wa
				LEFT JOIN AW_SRC.premium_singapore.acm001 AS wo ON wo.acno = wa.acno AND wo.docno = wa.cdocno AND wo.trnty1 = wa.ctrty1
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun ON sun.source_key=5 AND sun.Premium_AccountCode = wo.ac2

				LEFT JOIN AW_SRC.premium_singapore.acm001 AS j ON j.docno = wa.docno AND j.trnty1 = wa.trnty1 AND j.acno = wa.acno
		WHERE	wa.ctrty1 IN ('Q','V')
				AND wa.entdat BETWEEN @startdate AND @enddate
				AND sun.Sun6_AccountCode = '52008'
				AND j.trndat < '2015-04-01';

		DELETE FROM edw_staging.premium_sg.tds_account 
		WHERE JournalTypeCode = '1' AND TransactionRef1 IN (SELECT pw.trans_ref COLLATE DATABASE_DEFAULT FROM #preacquisition_writeoffs AS pw);


		DELETE FROM edw_staging.premium_sg.tds_account 
		WHERE JournalTypeCode = '2' AND TransactionRef1 IN (SELECT pw.trans_ref COLLATE DATABASE_DEFAULT FROM #preacquisition_writeoffs AS pw);


		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

        SELECT  @vn_max_event_id		= ISNULL(@vn_last_processed_event_id, @vn_max_event_id);
        SELECT  @vdt_data_datetime		= ( SELECT   sql_date
											FROM     ETL.dbo.day
											WHERE    today = 1
										  );
		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name	= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error,
			@ps_comment					= NULL,
            @pn_max_processed_event_id	= @vn_max_event_id;

        COMMIT TRANSACTION;
    END TRY


    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

        SET @vs_user_message			= 'Error: Loading table_name between '
											+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
											+ CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime	= @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error,
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;

		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name	= @vs_object_name,
			@user_message	= @vs_user_message,
            @status			= 0,
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH
