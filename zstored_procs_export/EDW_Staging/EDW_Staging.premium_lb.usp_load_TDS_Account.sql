-- Database: EDW_Staging
-- Schema: premium_lb
-- Procedure: usp_load_TDS_Account


CREATE PROCEDURE [premium_lb].[usp_load_TDS_Account] (@period DATETIME = NULL)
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

/*************Clean up staging table************/
TRUNCATE TABLE EDW_Staging.premium_lb.TDS_Account ;

/*************Get or Set start end dates of the current period************/
DECLARE @currentperiod DATETIME;
SELECT TOP 1 @currentperiod = current_partition_date FROM EDW_PREPROD.dbo.partition_manager
SET @period = ISNULL(@period,@currentperiod)

DECLARE	@startdate DATE,
		@enddate DATE
SELECT	@startdate = CONVERT(DATE,pap.accounting_period_close_date + 1) ,
		@enddate = CONVERT(DATE,ap.accounting_period_close_date) 
FROM	EDW_PREPROD.dbo.accounting_periods ap 
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods pap ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
WHERE	ap.accounting_period_date = @period ;

--PRINT	@startdate
--PRINT	@enddate

/*************stage all cash elements************/
IF OBJECT_ID('tempdb.dbo.#cash_elements') IS NOT NULL
DROP TABLE #cash_elements;

SELECT	DISTINCT
		sg.itmdes AS tgroup,
		s.itmdes + IIF(a.trnty1 IN ('Y','Z') AND a.acno = '' AND (cl.claim IS NOT NULL OR a.recno = 'VARIOUS'), '_Claim','') AS ttype,
		a.trangp,
		a.trnty1,
		a.docno,
		a.acno,
		a.trndat,
		a.entdat,
		CASE WHEN a.trangp = '2' THEN 'CLM'
			 WHEN a.trangp IN ('3','4') THEN 'CSH'
			 ELSE 'UW' END AS CashTransactionType,
		a.ac1,
		a.ac2,
		a.ref,
		a.policy,
		CAST(a.rencnt AS VARCHAR(3)) AS rencnt,
		CAST(a.endcnt AS VARCHAR(3)) AS endcnt,
		NULLIF(a.class,'') AS class, 
		NULLIF(NULLIF(a.prfcde,''),'NA') AS prfcde,
		IIF(x.acccod IN ('SR','SC'),'0','1') AS gross_ri,
		'' AS TransRef2,
		cl.claim,
		CASE WHEN SUBSTRING(ISNULL(x.acno,0),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(DAY,60,a.trndat) 
			 ELSE DATEADD(DAY,90,a.trndat) END AS SettlementDueDate
INTO	#cash_elements
FROM	AW_SRC.premium_labuan.acm001 a
		LEFT JOIN AW_SRC.premium_labuan.sym100 s ON s.itmcod = a.trnty1 AND s.tabcod = 'U002'
		LEFT JOIN AW_SRC.premium_labuan.sym100 sg ON sg.itmcod = a.trangp AND sg.tabcod = 'U003'
		LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = a.acno
		LEFT JOIN AW_SRC.premium_labuan.clm100 cl ON cl.claim = a.recno
WHERE	a.trndat BETWEEN @startdate AND @enddate
		AND ISNULL(a.ac1,'') != '' 
		AND ISNULL(a.ac2,'') != '' 

CREATE INDEX IX_docno_trnty1 ON #cash_elements(docno,trnty1);

/*************stage Receipts & Payments************/
--Bank Transactions
--Each Transactions may match to multiple C,D notes

INSERT	INTO EDW_Staging.premium_lb.TDS_Account 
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
		reporting_currency_code_1 ,
		reporting_currency_rate_1
		)
SELECT	  
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,ce.trndat) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,ce.trndat) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'1' AS JournalTypeCode ,
		'CSH' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		ce.gross_ri AS GrossRICode ,
		ISNULL('PLB'+g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		
		CAST(0 AS money) AS TotAllocAmtOrig ,
		CAST(0 AS money) AS TotAllocAmtUSD ,
		CAST(a.netamt AS MONEY) AS ClosedAmountOrig ,
		CAST(a.netloc AS MONEY) AS ClosedAmountUSD ,
		ce.SettlementDueDate AS SettlementDueDate ,
		'Q' AS Trans_Origin ,
		'-9999' AS PayeeCode ,
		LEFT(ce.ttype,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		ce.trnty1 + '_' + ce.docno + '_' + ce.acno AS Transref1 ,
		ce.TransRef2 AS Transref2 ,
		ce.CashTransactionType AS CashTransactionType ,
		6 AS source_key ,
		(CASE WHEN cm.CurrencyCode = 'USD' THEN 1.00000 ELSE fx.ExchangeRate END) AS ExchangeRate ,
		'' AS transaction_reference ,
		1 AS loaded_by_subquery ,
		ce.docno AS voucher_reference ,
		g.CurrencyCode AS reporting_currency_code_1,
		IIF(g.CurrencyCode IS NOT NULL,ABS(a.amt1/a.netamt),NULL) AS reporting_currency_rate_1
FROM	#cash_elements ce
		INNER JOIN AW_SRC.premium_labuan.acm001 a ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
		INNER JOIN etl.dbo.day d ON d.sql_date = ce.trndat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = a.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = ce.ac1 AND g.source_key = 6
WHERE	ce.tgroup IN ('Payments','Receipts');

/*************stage Adjustments************/
--FX differences

INSERT	INTO EDW_Staging.premium_lb.TDS_Account 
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
		voucher_reference
		)
SELECT	  
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,ce.trndat) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,ce.trndat) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'1' AS JournalTypeCode ,
		'CSH' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		ce.gross_ri AS GrossRICode ,
		ISNULL('PLB'+ g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST(a.amt1 AS MONEY) AS TotAllocAmtOrig ,
		CAST(a.amtl1 AS MONEY) AS TotAllocAmtUSD ,
		CAST(a.amt1 AS MONEY) AS ClosedAmountOrig ,
		CAST(a.amtl1 AS MONEY) AS ClosedAmountUSD ,
		ce.SettlementDueDate AS SettlementDueDate ,
		'Q' AS Trans_Origin ,
		'-9999' AS PayeeCode ,
		LEFT(ce.ttype,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		ISNULL(lob.EDWSectionCode,'-9999') AS TransactionLineOfBusinessCode ,
		'-9999' AS NarrativeGroupCode ,
		ce.trnty1 + '_' + ce.docno + '_' + ce.acno AS Transref1 ,
		ce.TransRef2 AS Transref2 ,
		'CSH' AS CashTransactionType ,
		6 AS source_key ,
		CASE WHEN a.netamt =0.00 AND a.netloc!=0.00 THEN 1.00 ELSE fx.ExchangeRate END AS ExchangeRate ,
		'' AS transaction_reference ,
		2 AS loaded_by_subquery ,
		ce.docno AS voucher_reference
FROM	#cash_elements ce
		INNER JOIN AW_SRC.premium_labuan.acm001 a ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
		INNER JOIN etl.dbo.day d ON d.sql_date = ce.trndat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = a.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = ce.ac2 AND g.source_key = 6
		LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 6 AND ce.class=lob.SectionCode
WHERE	ce.tgroup = 'Adjustments'

UNION ALL

/*************stage Adjustments************/
--Miscellaneous (buckets amt2,amt3)
SELECT	  
		--ISNULL(ce.policy + '_' + ce.rencnt + '_' + ce.class + '_' + ce.prfcde,'-9999') AS PolicySectionDetailCode,
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,ce.trndat) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,ce.trndat) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'1' AS JournalTypeCode ,
		'CSH' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		ce.gross_ri AS GrossRICode ,
		ISNULL('PLB'+ g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST(-a.amt2 AS MONEY) AS TotAllocAmtOrig ,
		CAST(-a.amtl2 AS MONEY) AS TotAllocAmtUSD ,
		CAST(-a.amt2 AS MONEY) AS ClosedAmountOrig ,
		CAST(-a.amtl2 AS MONEY) AS ClosedAmountUSD ,
		ce.SettlementDueDate AS SettlementDueDate ,
		'Q' AS Trans_Origin ,
		'-9999' AS PayeeCode ,
		LEFT(ce.ttype,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		ISNULL(lob.EDWSectionCode,'-9999') AS TransactionLineOfBusinessCode ,
		'-9999' AS NarrativeGroupCode ,
		ce.trnty1 + '_' + ce.docno + '_' + ce.acno AS Transref1 ,
		ce.TransRef2 AS Transref2 ,
		'CSH' AS CashTransactionType ,
		6 AS source_key ,
		CASE WHEN cm.CurrencyCode = 'USD' THEN 1.00 ELSE fx.ExchangeRate END AS ExchangeRate ,
		'' AS transaction_reference ,
		3 AS loaded_by_subquery ,
		ce.docno AS voucher_reference
FROM	#cash_elements ce
		INNER JOIN AW_SRC.premium_labuan.acm001 a ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
		INNER JOIN etl.dbo.day d ON d.sql_date = ce.trndat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = a.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = ce.ac2 AND g.source_key = 6
		LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 6 AND ce.class=lob.SectionCode
WHERE	ce.tgroup = 'Miscellaneous'
		AND a.amt2 != 0.00

UNION ALL

SELECT	  
		--ISNULL(ce.policy + '_' + ce.rencnt + '_' + ce.class + '_' + ce.prfcde,'-9999') AS PolicySectionDetailCode,
		'-9999' AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,ce.trndat) AS Time_TransactionDate ,
		(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
		d.kalido_join_date AS Time_ReportingDate ,
		d.kalido_join_date AS Time_EntryDate ,
		'1900M01D01' AS Time_AccountedFromDate ,
		'1900M01D01' AS Time_AccountedToDate ,
		ap2.kalido_join_date AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,ce.trndat) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		'1' AS JournalTypeCode ,
		'CSH' AS TransactionTypeCode ,
		cm.CurrencyCode AS OrigCurrencyCode ,
		ce.gross_ri AS GrossRICode ,
		ISNULL('PLB'+ g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST(-a.amt3 AS MONEY) AS TotAllocAmtOrig ,
		CAST(-a.amtl3 AS MONEY) AS TotAllocAmtUSD ,
		CAST(-a.amt3 AS MONEY) AS ClosedAmountOrig ,
		CAST(-a.amtl3 AS MONEY) AS ClosedAmountUSD ,
		ce.SettlementDueDate AS SettlementDueDate ,
		'Q' AS Trans_Origin ,
		'-9999' AS PayeeCode ,
		LEFT(ce.ttype,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		ISNULL(lob.EDWSectionCode,'-9999') AS TransactionLineOfBusinessCode ,
		'-9999' AS NarrativeGroupCode ,
		ce.trnty1 + '_' + ce.docno + '_' + ce.acno AS Transref1 ,
		ce.TransRef2 AS Transref2 ,
		'CSH' AS CashTransactionType ,
		6 AS source_key ,
		CASE WHEN cm.CurrencyCode = 'USD' THEN 1.00 ELSE fx.ExchangeRate END AS ExchangeRate ,
		'' AS transaction_reference ,
		3 AS loaded_by_subquery ,
		ce.docno AS voucher_reference
FROM	#cash_elements ce
		INNER JOIN AW_SRC.premium_labuan.acm001 a ON a.acno = ce.acno AND a.docno = ce.docno AND a.trnty1 = ce.trnty1
		INNER JOIN etl.dbo.day d ON d.sql_date = ce.trndat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = a.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = a.ac3 AND g.source_key = 6
		LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 6 AND ce.class=lob.SectionCode
WHERE	ce.tgroup = 'Miscellaneous'
		AND a.amt3 != 0.00



-- =============================================
-- stage allocation rows
-- =============================================

INSERT	INTO EDW_Staging.premium_lb.TDS_Account 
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
		voucher_reference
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
		IIF(x.acccod IN ('SR','SC'),'0','1') AS GrossRICode ,
		ISNULL('PLB' + g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST( 0 AS MONEY) AS TotAllocAmtOrig ,
		CAST( 0 AS MONEY) AS TotAllocAmtUSD ,
		CAST( dt.netamt AS MONEY) AS ClosedAmountOrig ,
		CAST( dt.netloc AS MONEY) AS ClosedAmountUSD ,
		dtm.trndat AS SettlementDueDate ,
		'-9999' AS Trans_Origin ,  
		'-9999' AS PayeeCode ,
		LEFT('Match_' + cd_grp.itmdes,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		dt.ctrty1 + '_' + dt.cdocno + '_' + dt.acno AS Transref1 ,
		--dt.trnty1 + '_' + dt.docno + '_' + dt.acno AS Transref2 ,
		dt.trnty1 + '_' + dt.docno +'_' + dt.acno AS Transref2 ,
		'CSH' AS CashTransactionType ,
		6 AS source_key ,
		fx.ExchangeRate AS ExchangeRate,
		CAST(dt.recseq AS VARCHAR(20)) + '_' + CAST(dtm.endcnt AS VARCHAR(3)) + '_'+ CAST(dtm.insno AS VARCHAR(3)) AS transaction_reference ,
		5 AS loaded_by_subquery,
		dt.cjono voucher_reference
FROM	AW_SRC.premium_labuan.acd001 dt
		--INNER JOIN AW_SRC.premium_labuan.acd001 m_pr ON m_pr.cdocno = dt.docno AND m_pr.cjono = dt.cjono AND m_pr.ctrty1 = dt.trnty1 AND m_pr.acno = dt.acno
		INNER JOIN AW_SRC.premium_labuan.acm001 dtm ON dtm.docno = dt.docno AND dtm.trnty1 = dt.trnty1 AND dtm.acno = dt.acno
		
		LEFT JOIN AW_SRC.premium_labuan.acm001 m_prm ON m_prm.docno = dt.cdocno AND m_prm.trnty1 = dt.ctrty1 AND m_prm.acno = dt.acno
		LEFT JOIN AW_SRC.premium_labuan.sym100 cd_grp ON cd_grp.tabcod = 'U003' AND cd_grp.itmcod=dtm.trangp
		LEFT JOIN AW_SRC.premium_labuan.sym100 cd_trn ON cd_trn.tabcod = 'U002' AND cd_trn.itmcod=dtm.trnty1

		INNER JOIN etl.dbo.day d ON d.sql_date = dt.entdat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = dtm.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = m_prm.ac1 AND g.source_key = 6
		LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = dtm.acno
WHERE	dt.entdat BETWEEN @startdate AND @enddate
		AND dt.netamt != 0;

--stage settlement diff rows that were allocated in an earlier period
INSERT	INTO EDW_Staging.premium_lb.TDS_Account 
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
		voucher_reference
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
		IIF(x.acccod IN ('SR','SC'),'0','1') AS GrossRICode ,
		ISNULL('PLB' + g.sun6_AccountCode,'-9999') AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CAST( 0 AS MONEY) AS TotAllocAmtOrig ,
		CAST( 0 AS MONEY) AS TotAllocAmtUSD ,
		CAST( 0.001 AS MONEY) AS ClosedAmountOrig ,
		CAST( dt.netloc  AS MONEY) AS ClosedAmountUSD ,
		dtm.trndat AS SettlementDueDate ,
		'-9999' AS Trans_Origin ,  
		'-9999' AS PayeeCode ,
		LEFT('Match_' + cd_grp.itmdes,30) AS TransDesc ,
		'2' AS AllocationStatus ,
		'LABUAN' AS TransactionBranchCode ,
		'-9999' AS TransactionBrokerCode ,
		'AWLB' AS TransactionInsuredCode ,
		'-9999' AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		'FX GAIN/LOSS ADJ' AS Transref1 ,
		--dt.trnty1 + '_' + dt.docno + '_' + dt.acno AS Transref2 ,
		dt.trnty1 + '_' + dt.docno +'_' + dt.acno AS Transref2 ,
		'CSH' AS CashTransactionType ,
		6 AS source_key ,
		fx.ExchangeRate AS ExchangeRate,
		CAST(dt.recseq AS VARCHAR(20)) + '_' + CAST(dtm.endcnt AS VARCHAR(3)) + '_'+ CAST(dtm.insno AS VARCHAR(3)) AS transaction_reference ,
		5 AS loaded_by_subquery,
		dt.cjono voucher_reference
FROM	AW_SRC.premium_labuan.acd001 dt
		--INNER JOIN AW_SRC.premium_labuan.acd001 m_pr ON m_pr.cdocno = dt.docno AND m_pr.cjono = dt.cjono AND m_pr.ctrty1 = dt.trnty1 AND m_pr.acno = dt.acno
		INNER JOIN AW_SRC.premium_labuan.acm001 dtm ON dtm.docno = dt.docno AND dtm.trnty1 = dt.trnty1 AND dtm.acno = dt.acno
		
		LEFT JOIN AW_SRC.premium_labuan.acm001 m_prm ON m_prm.docno = dt.cdocno AND m_prm.trnty1 = dt.ctrty1 AND m_prm.acno = dt.acno
		LEFT JOIN AW_SRC.premium_labuan.sym100 cd_grp ON cd_grp.tabcod = 'U003' AND cd_grp.itmcod=dtm.trangp
		LEFT JOIN AW_SRC.premium_labuan.sym100 cd_trn ON cd_trn.tabcod = 'U002' AND cd_trn.itmcod=dtm.trnty1

		INNER JOIN etl.dbo.day d ON d.sql_date = dt.entdat
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') ap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap2 ON ap2.accounting_period_key = ap.accounting_period_key
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = dtm.curcod
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = cm.CurrencyCode COLLATE	DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes g ON g.Premium_AccountCode = m_prm.ac1 AND g.source_key = 6
		LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = dtm.acno
WHERE	dt.entdat BETWEEN @startdate AND @enddate
		AND dt.netamt = 0 AND dt.netloc != 0
		--AND (dt.trnty1  NOT  IN ('A','B') OR (dt.trnty1  IN ('A','B') AND IIF(x.acccod IN ('SR','SC'),'0','1') = '0'))

-- =============================================
-- update TRANS_REF2 values for installment cases
-- =============================================
;WITH  gross_installments
AS
(
SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2_mstr,
        a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref2,a.instot,a.insno	
FROM    AW_SRC.premium_labuan.acm001 AS a
        INNER JOIN AW_SRC.premium_labuan.acm001 AS am ON am.policy = a.policy     AND am.rencnt = a.rencnt AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1
WHERE   a.trndat >= '2015-04-01'
        AND a.trnty1 IN ('M','O','R','T')
        AND a.instot > 1
        AND a.insno > 1
)

update	stg
SET		stg.TransactionRef2 = g.trans_ref2_mstr
from	EDW_Staging.premium_lb.tds_account AS stg
		INNER join gross_installments g ON g.trans_ref2 = stg.TransactionRef2 COLLATE DATABASE_DEFAULT 
WHERE	stg.source_key = 6       
		AND stg.JournalTypeCode = 2
		AND stg.TransDesc = 'Match_Premium & Commission'

;WITH	ri_installments
AS
(
SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2_mstr,
        a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref2,a.instot,a.insno	
FROM    AW_SRC.premium_labuan.acm001 AS a
        INNER JOIN AW_SRC.premium_labuan.acm001 AS am ON am.policy = a.policy AND am.rencnt = a.rencnt AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1
WHERE   a.trndat >= '2015-04-01'
        AND a.trnty1 IN ('P','U')
        AND a.instot > 1
        AND a.insno > 1
)
update	stg
SET		stg.TransactionRef2 = g.trans_ref2_mstr
from	EDW_Staging.premium_lb.tds_account AS stg
		INNER join ri_installments g ON g.trans_ref2 = stg.TransactionRef2 COLLATE DATABASE_DEFAULT 
WHERE	stg.source_key = 6       
		AND stg.JournalTypeCode = 2
		AND stg.TransDesc = 'Match_Premium & Commission'		

-- =============================================
-- update defaults and hash value
-- =============================================

UPDATE	EDW_Staging.premium_lb.tds_account
SET		BankCode = CASE WHEN CashTransactionType != 'CSH' THEN '-9999' ELSE Bankcode END  ,
		BankName = CASE WHEN CashTransactionType != 'CSH' THEN 'Uncoded' ELSE Bankcode END ,
		Payment_type = '-9999',
		TransactionASLOB = '-9999',
		TransactionLineOfBusinessCode = ISNULL(TransactionLineOfBusinessCode,'-9999'),
		PreAllocationGroup = '-9999',
		EntryUserCode = '-9999'

UPDATE  EDW_Staging.premium_lb.TDS_Account
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(PolicySectionDetailCode,
											AccountMaster,
											JournalTypeCode,
											TransactionRef1,
											TransactionRef2,
											TransDesc,
											Time_AccountingPeriod,
											CAST(ClosedAmountOrig AS VARCHAR(15)),
											transaction_reference
											)) AS VARCHAR(20)),
				Concatenated_Unique_Identifier = CAST(CONCAT(PolicySectionDetailCode,'_',
											AccountMaster,'_',
											JournalTypeCode,'_',
											TransactionRef1,'_',
											TransactionRef2,'_',
											TransDesc,'_',
											Time_AccountingPeriod,'_',
											CAST(ClosedAmountOrig AS VARCHAR(15)),'_',
											transaction_reference
											)	AS VARCHAR(200))
        WHERE   source_key = 6;	
		
/*********** Excluding Pre-acquisition write offs ***********/	

IF OBJECT_ID('tempdb.dbo.#preacquisition_writeoffs') IS NOT NULL
DROP TABLE #preacquisition_writeoffs;

SELECT	DISTINCT
		CONCAT(wa.ctrty1,'_',wa.cdocno,'_',wa.acno) AS trans_ref
INTO	#preacquisition_writeoffs
FROM	AW_SRC.premium_labuan.acd001 AS wa
		LEFT JOIN AW_SRC.premium_labuan.acm001 AS wo ON wo.acno = wa.acno AND wo.docno = wa.cdocno AND wo.trnty1 = wa.ctrty1
		LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun ON sun.source_key=6 AND sun.Premium_AccountCode = wo.ac2

		LEFT JOIN AW_SRC.premium_labuan.acm001 AS j ON j.docno = wa.docno AND j.trnty1 = wa.trnty1 AND j.acno = wa.acno
WHERE	wa.ctrty1 IN ('Q','V')
		AND wa.entdat BETWEEN @startdate AND @enddate
		AND sun.Sun6_AccountCode = '52008'
		AND j.trndat < '2015-04-01';

DELETE FROM edw_staging.premium_lb.tds_account 
WHERE JournalTypeCode = '1' AND TransactionRef1 IN (SELECT pw.trans_ref COLLATE DATABASE_DEFAULT FROM #preacquisition_writeoffs AS pw);


DELETE FROM edw_staging.premium_lb.tds_account 
WHERE JournalTypeCode = '2' AND TransactionRef1 IN (SELECT pw.trans_ref COLLATE DATABASE_DEFAULT FROM #preacquisition_writeoffs AS pw);


		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		
		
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
