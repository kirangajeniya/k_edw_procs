-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_edw_2


--exec [EDW_PREPROD].[dbo].[usp_load_rs_direct_underwriting_edw_2] 2

CREATE PROC [dbo].[usp_load_rs_direct_underwriting_edw_2]
(@p_source_key TINYINT)
AS
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @vs_process_name VARCHAR(100),        -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT,
        @vn_max_processed_event_id BIGINT,
        @vn_max_external_event_id BIGINT,
        @vdt_process_start_datetime DATETIME, -- run start time  
        @vdt_process_end_datetime DATETIME,   -- run end time  
        @vn_rows_processed BIGINT,            -- rows inserted  
        @vdt_data_datetime DATETIME,          -- data processed up to  
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT;

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

SELECT @vn_max_processed_event_id = max_processed_event_id
FROM ETL.dbo.etl_controller
WHERE process_name = @vs_process_name;

BEGIN TRY

    BEGIN TRANSACTION;

    --list the new audit numbers to load into RSDU--
    SELECT DISTINCT
           TDS.AUDIT_NBR AS audit_number
    INTO #missing_rs_audit_numbers
    FROM EDW_PREPROD.edw2.tds_direct_underwriting TDS
        LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU
            ON TDS.AUDIT_NBR = RSU.AUDIT_NBR
               AND TDS.source_key = RSU.source_key
    WHERE TDS.source_key = @p_source_key
          AND TDS.insert_datetime > GETDATE() - 15
          AND RSU.AUDIT_NBR IS NULL;

    CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
    ON #missing_rs_audit_numbers (audit_number);

	-- TEMPORARY STORAGE FOR NEW AUDIT NUMBERS
	--IF @@SERVERNAME = 'AWCHDEDWSQL01' OR @@SERVERNAME = 'AWNJTEDWETL02'
	--BEGIN
	--	IF NOT EXISTS ( SELECT  1
	--					FROM    sys.tables
	--					WHERE   object_id = OBJECT_ID('dbo.TDS_DIRECT_UNDERWRITING_NEW_AUDIT_NUMBERS') )
	--	BEGIN

	--		CREATE TABLE dbo.TDS_DIRECT_UNDERWRITING_NEW_AUDIT_NUMBERS(
	--			[source_key] TINYINT NULL,
	--			[audit_number] [varchar](200) NULL,
	--			[insert_datetime] DATETIME NULL
	--		) ON [PRIMARY]
	--	END
	--	INSERT INTO dbo.TDS_DIRECT_UNDERWRITING_NEW_AUDIT_NUMBERS
	--	SELECT 
	--		@p_source_key AS source_key,
	--		audit_number,
	--		GETDATE() AS insert_datetime
	--	FROM #missing_rs_audit_numbers
	--END
	-- END: TEMPORARY STORAGE FOR NEW AUDIT NUMBERS

	
    INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
    (
        DIRECT_MSTR_PLCY_OID,
        CEDED_MSTR_PLCY_OID,
        ACCOUNTED_FROM_DAY__OID,
        ACCOUNTED_TO_DAY__OID,
        ACCOUNTING_DAY__OID,
        ACCOUNTING_PERIOD_MONTH__,
        ACC_SEQ_OID,
        ENTRY_DATE_DAY__OID,
        GROSS_RI_OID,
        JRNL_OID,
        ORIG_ORIG_CURR_OID,
        PART_OID,
        PAYEE_OID,
        PREM_FLG_OID,
        REPORTING_DAY__OID,
        REV_CD_OID,
        TRANSACTION_DATE_DAY__OID,
        TXN_TYPE_OID,
        ORIGN_BRKR_OID,
        CLM_SECT_OID,
        TXN_BRCH_OID,
        TRANSACTION_ASSURED_OID,
        TRANSACTION_BROKER_OID,
        TRANSACTION_INSURER_OID,
        NARRATIVE_OID,
        ALLOC_STATUS_OID,
        SETTLEMENT_ORIG_CURR_OID,
        TRANSACTION_LOB_OID,
        TRANSACTION_ASLOB_OID,
        TXN_PROD_DEPT_CD,
        TXN_PROD_DEPT_NM,
        PREALLOCATION_GROUP_OID,
        ADJ_ACCT_PERIOD_MONTH__OI,
        TRANSACTION_DATE,
        TRANSACTION_REFERENCE,
        AUDIT_NBR,
        TOTAL_EARNINGS_DAYS,
        EARNINGS_START_DATE,
        EARNINGS_END_DATE,
        STATSHEADERSEQ,
        StatsSecSeq,
        StatsAmtSeq,
        StatsLedgerSeq,
        StatsPostingSeq,
        TRANS_DESC,
        TRANS_REF1,
        TRANS_REF2,
        SETTL_DUE_DT,
        TRANSACTIONICPFLAG,
        TRANSACTIONICP,
        MISC_EXP,
        MISC_EXP_USD,
        DIRECT_TAX,
        CLSD_AMT_ORIG,
        WRITE_OFF_AMT_ORIG,
        WRITEOFFAMTSETT,
        WRITE_OFF_AMT_USD,
        CLSD_AMT_USD,
        SETTLE_EXC_DIFF_USD,
        TOT_ALLOC_AMT_ORIG,
        TOT_ALLOC_AMT_USD,
        TOT_UNALLOCATED_ORIG_CALC,
        TOT_UNALLOCATED_USD_CALC,
        DIRECT_TAX_USD,
        CEDING_FUNDS_WH,
        CEDING_FUNDS_WH_USD,
        CEDING_RNDNG_ERR,
        ACQUISITIONCOST,
        ACQUISITION_COST_USD,
        AWAC_RI_OVERRIDE,
        AWAC_RI_OVERRIDE_USD,
        BROKERAGEUSD,
        CEDED_ACQUISITION_COST,
        CEDED_ACQUISITION_COST_US,
        CEDED_AWAC_RI_OVERRIDE,
        CEDED_AWAC_RI_OVERRRIDE_U,
        CEDED_BROKERAGE,
        CEDED_BROKERAGE_USD,
        CEDED_COMMISSION,
        CEDED_COMMISSION_USD,
        AUTH_CLM_PD,
        AUTH_CLM_PD_RI,
        AUTH_CLM_PD_RIUSD,
        AUTH_CLM_PD_USD,
        CEDING_COMMISSION,
        CEDING_COMMISSION_USD,
        CEDED_INSURANCE_TAX,
        CEDED_INSURANCE_TAX__USD_,
        PREMIUM_TAX,
        PREMIUM_TAX_USD,
        RNDNG_ERR,
        RNDNG_ERR_USD,
        CEDED_FEE_INCOME,
        CEDED_FEE_INCOME_USD,
        CEDED_FET_DED,
        CEDED_FET_DED_USD,
        CEDED_MISC_EXP,
        CEDED_MISC_EXP_USD,
        CEDED_PREM_TAX_AS_DED,
        CEDED_PREM_TAX_DED_USD,
        TOT_UNALLOCATED_ORIG,
        TOT_UNALLOCATED_USD,
        BROKERAGE,
        CEDING_RNDNG_ERR_USD,
        CEDEDPREMIUM,
        CEDEDPREMIUMUSD,
        COMMISION,
        COMMISSIONUSD,
        FINANCIALS_EXCHANGE_RATE,
        INSURANCE_PREMIUM_TAX,
        INSURANCE_PREMIUM_TAX_USD,
        INSURANCE_TAX,
        INS_TX_ADD_ORIG,
        INS_TX_ADD_USD,
        INS_TX_DED_ORIG,
        INS_TX_DED_USD,
        INSURANCE_TAX_USD,
        LAE,
        LAE_USD,
        NETPREMIUM,
        NETPREMIUMUSD,
        PREMIUM,
        PREMIUMUSD,
        SHARE_OF_WHOLE_PCT,
        TRANSACTION_AMOUNT,
        TRANSACTION_AMOUNT__USD_,
        CEDED_TAX_USD,
        CEDED_INS_TAX_ADD_ORIG,
        CEDED_INS_TAX_ADD_USD,
        CEDED_INS_TAX_DEDUCT_ORIG,
        CEDED_INS_TAX_DEDUCT_USD,
        CEDED_TAX,
        FEE_INCOME,
        FEE_INCOME_USD,
        FET_DEDUTION,
        CEDEDNETPREMIUM,
        CEDEDNETPREMIUMUSD,
        FET_DEDUTION_USD,
        FUNDS_WH,
        FUNDS_WH_USD,
        CEDED_LAE,
        CEDED_LAE_USD,
        CEDED_PREMIUM_PERCENTAGE,
        SIGN_LN_PCT,
        ACTL_SGN_LN_PCT,
        ACTL_SGN_ORDER_PCT,
        TREATY_CLAWBACK,
        FAC_CLAWBACK,
        TREATY_CLAWBACK_USD,
        FAC_CLAWBACK_USD,
        GST_TX_ADD_ORIG,
        GST_TX_ADD_USD,
        GST_TX_DED_ORIG,
        GST_TX_DED_USD,
        CEDED_GST_TX_ADD_ORIG,
        CEDED_GST_TX_ADD_USD,
        CEDED_GST_TX_DEDUCT_ORIG,
        CEDED_GST_TX_DEDUCT_USD,
        accounting_period_date,
        source_key,
        is_procede,
        BUSINESSTYPECODE,
        RPTCURR1_CD,
        RPTCURR2_CD,
        RPTCURR1,
        RPTCURR2,
        GD8,
        REINSDESIGNATIONCODE1,
        REINSDESIGNATIONCODE2,
		--Enabled (fields already had existed in RS_DIRECT_UNDERWRITING Table) 
		--on 11/21/2019 For Dragon data
		AORTA_TRX_ID,
		POLICY_ACCOUNT_ZIP,
		FINPRODGROUP,
		PREM_W_TRIA_ORIG,
		PREM_W_TRIA_USD,
		COVERAGE,
		DARWIN_TRX_ID,
		POLICY_PRODUCT_ID,
		POLICY_TRX_COMMENTS,
		POLICY_TRX_PROCESSOR,
		POLICY_TRX_REASON,
		RESERVEGROUP,
		UND_COMM_RATE,
		FairFax_Worldwide
    )
    SELECT CAST(s.DIRECT_MSTR_PLCY_OID AS VARCHAR(30)) AS DIRECT_MSTR_PLCY_OID,
           CAST(s.CEDED_MSTR_PLCY_OID AS VARCHAR(100)) AS CEDED_MSTR_PLCY_OID,
           CAST(s.ACCOUNTED_FROM_DAY__OID AS VARCHAR(10)) AS ACCOUNTED_FROM_DAY__OID,
           CAST(s.ACCOUNTED_TO_DAY__OID AS VARCHAR(10)) AS ACCOUNTED_TO_DAY__OID,
           CAST(s.ACCOUNTING_DAY__OID AS VARCHAR(10)) AS ACCOUNTING_DAY__OID,
           CAST(s.ACCOUNTING_PERIOD_MONTH__ AS VARCHAR(10)) AS ACCOUNTING_PERIOD_MONTH__,
           CAST(s.ACC_SEQ_OID AS VARCHAR(10)) AS ACC_SEQ_OID,
           CAST(s.ENTRY_DATE_DAY__OID AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID,
           CAST(s.GROSS_RI_OID AS VARCHAR(10)) AS GROSS_RI_OID,
           CAST(s.JRNL_OID AS VARCHAR(10)) AS JRNL_OID,
           CAST(s.ORIG_ORIG_CURR_OID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID,
           CAST(s.PART_OID AS VARCHAR(30)) AS PART_OID,
           CAST(s.PAYEE_OID AS VARCHAR(10)) AS PAYEE_OID,
           CAST(s.PREM_FLG_OID AS VARCHAR(10)) AS PREM_FLG_OID,
           CAST(s.REPORTING_DAY__OID AS VARCHAR(10)) AS REPORTING_DAY__OID,
           CAST(s.REV_CD_OID AS VARCHAR(10)) AS REV_CD_OID,
           CAST(s.TRANSACTION_DATE_DAY__OID AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID,
           CAST(s.TXN_TYPE_OID AS VARCHAR(10)) AS TXN_TYPE_OID,
           CAST(s.ORIGN_BRKR_OID AS VARCHAR(10)) AS ORIGN_BRKR_OID,
           CAST(s.CLM_SECT_OID AS VARCHAR(30)) AS CLM_SECT_OID,
           CAST(s.TXN_BRCH_OID AS VARCHAR(10)) AS TXN_BRCH_OID,
           CAST(s.TRANSACTION_ASSURED_OID AS VARCHAR(10)) AS TRANSACTION_ASSURED_OID,
           CAST(s.TRANSACTION_BROKER_OID AS VARCHAR(10)) AS TRANSACTION_BROKER_OID,
           CAST(s.TRANSACTION_INSURER_OID AS VARCHAR(10)) AS TRANSACTION_INSURER_OID,
           CAST(s.NARRATIVE_OID AS VARCHAR(10)) AS NARRATIVE_OID,
           CAST(s.ALLOC_STATUS_OID AS VARCHAR(10)) AS ALLOC_STATUS_OID,
           CAST(s.SETTLEMENT_ORIG_CURR_OID AS VARCHAR(10)) AS SETTLEMENT_ORIG_CURR_OID,
           CAST(s.TRANSACTION_LOB_OID AS VARCHAR(10)) AS TRANSACTION_LOB_OID,
           CAST(s.TRANSACTION_ASLOB_OID AS VARCHAR(10)) AS TRANSACTION_ASLOB_OID,
           CAST(s.TXN_PROD_DEPT_CD AS VARCHAR(10)) AS TXN_PROD_DEPT_CD,
           CAST(s.TXN_PROD_DEPT_NM AS VARCHAR(50)) AS TXN_PROD_DEPT_NM,
           CAST(s.PREALLOCATION_GROUP_OID AS VARCHAR(10)) AS PREALLOCATION_GROUP_OID,
           CAST(s.ADJ_ACCT_PERIOD_MONTH__OI AS VARCHAR(10)) AS ADJ_ACCT_PERIOD_MONTH__OI,
           s.TRANSACTION_DATE AS TRANSACTION_DATE,
           CAST(s.TRANSACTION_REFERENCE AS VARCHAR(255)) AS TRANSACTION_REFERENCE,
           CASE
               WHEN source_key IN ( 5, 6, 7, 8, 9, 10, 11, 13,3) THEN
                   s.audit_number
               ELSE
                   CAST(s.AUDIT_NBR AS VARCHAR(255))
           END AS AUDIT_NBR,
           CAST(s.TOTAL_EARNINGS_DAYS AS DECIMAL(20, 2)) AS TOTAL_EARNINGS_DAYS,
           s.EARNINGS_START_DATE AS EARNINGS_START_DATE,
           s.EARNINGS_END_DATE AS EARNINGS_END_DATE,
           CAST(s.STATSHEADERSEQ AS VARCHAR(255)) AS STATSHEADERSEQ,
           CAST(s.StatsSecSeq AS VARCHAR(255)) AS StatsSecSeq,
           CAST(s.StatsAmtSeq AS VARCHAR(255)) AS StatsAmtSeq,
           CAST(s.StatsLedgerSeq AS VARCHAR(255)) AS StatsLedgerSeq,
           CAST(s.StatsPostingSeq AS VARCHAR(255)) AS StatsPostingSeq,
           CAST(s.TRANS_DESC AS VARCHAR(255)) AS TRANS_DESC,
           CAST(s.TRANS_REF1 AS VARCHAR(255)) AS TRANS_REF1,
           RTRIM(CAST(s.TRANS_REF2 AS VARCHAR(255))) AS TRANS_REF2,
           s.SETTL_DUE_DT AS SETTL_DUE_DT,
           CAST(s.TRANSACTIONICPFLAG AS VARCHAR(255)) AS TRANSACTIONICPFLAG,
           CAST(s.TRANSACTIONICP AS DECIMAL(20, 2)) AS TRANSACTIONICP,
           CAST(SUM(s.MISC_EXP) AS DECIMAL(20, 2)) AS MISC_EXP,
           CAST(SUM(s.MISC_EXP_USD) AS DECIMAL(20, 2)) AS MISC_EXP_USD,
           CAST(SUM(s.DIRECT_TAX) AS DECIMAL(20, 2)) AS DIRECT_TAX,
           CAST(SUM(s.CLSD_AMT_ORIG) AS DECIMAL(20, 4)) AS CLSD_AMT_ORIG,
           CAST(SUM(s.WRITE_OFF_AMT_ORIG) AS DECIMAL(20, 4)) AS WRITE_OFF_AMT_ORIG,
           CAST(SUM(s.WRITEOFFAMTSETT) AS DECIMAL(20, 4)) AS WRITEOFFAMTSETT,
           CAST(SUM(s.WRITE_OFF_AMT_USD) AS DECIMAL(20, 4)) AS WRITE_OFF_AMT_USD,
           CAST(SUM(s.CLSD_AMT_USD) AS DECIMAL(20, 4)) AS CLSD_AMT_USD,
           CAST(SUM(s.SETTLE_EXC_DIFF_USD) AS DECIMAL(20, 4)) AS SETTLE_EXC_DIFF_USD,
           CAST(SUM(s.TOT_ALLOC_AMT_ORIG) AS DECIMAL(20, 4)) AS TOT_ALLOC_AMT_ORIG,
           CAST(SUM(s.TOT_ALLOC_AMT_USD) AS DECIMAL(20, 4)) AS TOT_ALLOC_AMT_USD,
           case when @p_source_key = 3 then 0 else CAST(ISNULL(SUM(s.CLSD_AMT_ORIG), 0) - ISNULL(SUM(s.TOT_ALLOC_AMT_ORIG), 0)
                - ISNULL(SUM(s.WRITE_OFF_AMT_ORIG), 0) AS DECIMAL(20, 4)) end AS TOT_UNALLOCATED_ORIG_CALC,
           case when @p_source_key = 3 then 0 else CAST(ISNULL(SUM(s.CLSD_AMT_USD), 0) - ISNULL(SUM(s.TOT_ALLOC_AMT_USD), 0)
                - ISNULL(SUM(s.WRITE_OFF_AMT_USD), 0) - ISNULL(SUM(s.SETTLE_EXC_DIFF_USD), 0) AS DECIMAL(20, 4)) end AS TOT_UNALLOCATED_USD_CALC,
           CAST(SUM(s.DIRECT_TAX_USD) AS DECIMAL(20, 2)) AS DIRECT_TAX_USD,
           CAST(SUM(s.CEDING_FUNDS_WH) AS DECIMAL(20, 2)) AS CEDING_FUNDS_WH,
           CAST(SUM(s.CEDING_FUNDS_WH_USD) AS DECIMAL(20, 2)) AS CEDING_FUNDS_WH_USD,
           CAST(SUM(s.CEDING_RNDNG_ERR) AS DECIMAL(20, 2)) AS CEDING_RNDNG_ERR,
           CAST(SUM(s.ACQUISITIONCOST) AS DECIMAL(20, 2)) AS ACQUISITIONCOST,
           CAST(SUM(s.ACQUISITION_COST_USD) AS DECIMAL(20, 2)) AS ACQUISITION_COST_USD,
           CAST(SUM(s.AWAC_RI_OVERRIDE) AS DECIMAL(20, 2)) AS AWAC_RI_OVERRIDE,
           CAST(SUM(s.AWAC_RI_OVERRIDE_USD) AS DECIMAL(20, 2)) AS AWAC_RI_OVERRIDE_USD,
           CAST(SUM(s.BROKERAGEUSD) AS DECIMAL(20, 2)) AS BROKERAGEUSD,
           CAST(SUM(s.CEDED_ACQUISITION_COST) AS DECIMAL(20, 2)) AS CEDED_ACQUISITION_COST,
           CAST(SUM(s.CEDED_ACQUISITION_COST_US) AS DECIMAL(20, 2)) AS CEDED_ACQUISITION_COST_US,
           CAST(SUM(s.CEDED_AWAC_RI_OVERRIDE) AS DECIMAL(20, 2)) AS CEDED_AWAC_RI_OVERRIDE,
           CAST(SUM(s.CEDED_AWAC_RI_OVERRRIDE_U) AS DECIMAL(20, 2)) AS CEDED_AWAC_RI_OVERRRIDE_U,
           CAST(SUM(s.CEDED_BROKERAGE) AS DECIMAL(20, 2)) AS CEDED_BROKERAGE,
           CAST(SUM(s.CEDED_BROKERAGE_USD) AS DECIMAL(20, 2)) AS CEDED_BROKERAGE_USD,
           CAST(SUM(s.CEDED_COMMISSION) AS DECIMAL(20, 2)) AS CEDED_COMMISSION,
           CAST(SUM(s.CEDED_COMMISSION_USD) AS DECIMAL(20, 2)) AS CEDED_COMMISSION_USD,
           CAST(SUM(s.AUTH_CLM_PD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD,
           CAST(SUM(s.AUTH_CLM_PD_RI) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_RI,
           CAST(SUM(s.AUTH_CLM_PD_RIUSD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_RIUSD,
           CAST(SUM(s.AUTH_CLM_PD_USD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_USD,
           CAST(SUM(s.CEDING_COMMISSION) AS DECIMAL(20, 2)) AS CEDING_COMMISSION,
           CAST(SUM(s.CEDING_COMMISSION_USD) AS DECIMAL(20, 2)) AS CEDING_COMMISSION_USD,
           CAST(SUM(s.CEDED_INSURANCE_TAX) AS DECIMAL(20, 2)) AS CEDED_INSURANCE_TAX,
           CAST(SUM(s.CEDED_INSURANCE_TAX__USD_) AS DECIMAL(20, 2)) AS CEDED_INSURANCE_TAX__USD_,
           CAST(SUM(s.PREMIUM_TAX) AS DECIMAL(20, 2)) AS PREMIUM_TAX,
           CAST(SUM(s.PREMIUM_TAX_USD) AS DECIMAL(20, 2)) AS PREMIUM_TAX_USD,
           CAST(SUM(s.RNDNG_ERR) AS DECIMAL(20, 2)) AS RNDNG_ERR,
           CAST(SUM(s.RNDNG_ERR_USD) AS DECIMAL(20, 2)) AS RNDNG_ERR_USD,
           CAST(SUM(s.CEDED_FEE_INCOME) AS DECIMAL(20, 2)) AS CEDED_FEE_INCOME,
           CAST(SUM(s.CEDED_FEE_INCOME_USD) AS DECIMAL(20, 2)) AS CEDED_FEE_INCOME_USD,
           CAST(SUM(s.CEDED_FET_DED) AS DECIMAL(20, 2)) AS CEDED_FET_DED,
           CAST(SUM(s.CEDED_FET_DED_USD) AS DECIMAL(20, 2)) AS CEDED_FET_DED_USD,
           CAST(SUM(s.CEDED_MISC_EXP) AS DECIMAL(20, 2)) AS CEDED_MISC_EXP,
           CAST(SUM(s.CEDED_MISC_EXP_USD) AS DECIMAL(20, 2)) AS CEDED_MISC_EXP_USD,
           CAST(SUM(s.CEDED_PREM_TAX_AS_DED) AS DECIMAL(20, 2)) AS CEDED_PREM_TAX_AS_DED,
           CAST(SUM(s.CEDED_PREM_TAX_DED_USD) AS DECIMAL(20, 2)) AS CEDED_PREM_TAX_DED_USD,
           CAST(SUM(s.TOT_UNALLOCATED_ORIG) AS DECIMAL(20, 2)) AS TOT_UNALLOCATED_ORIG,
           CAST(SUM(s.TOT_UNALLOCATED_USD) AS DECIMAL(20, 2)) AS TOT_UNALLOCATED_USD,
           CAST(SUM(s.BROKERAGE) AS DECIMAL(20, 2)) AS BROKERAGE,
           CAST(SUM(s.CEDING_RNDNG_ERR_USD) AS DECIMAL(20, 2)) AS CEDING_RNDNG_ERR_USD,
           CAST(SUM(s.CEDEDPREMIUM) AS DECIMAL(20, 2)) AS CEDEDPREMIUM,
           CAST(SUM(s.CEDEDPREMIUMUSD) AS DECIMAL(20, 2)) AS CEDEDPREMIUMUSD,
           CAST(SUM(s.COMMISION) AS DECIMAL(20, 2)) AS COMMISION,
           CAST(SUM(s.COMMISSIONUSD) AS DECIMAL(20, 2)) AS COMMISSIONUSD,
           CAST(SUM(s.FINANCIALS_EXCHANGE_RATE) AS DECIMAL(20, 8)) AS FINANCIALS_EXCHANGE_RATE,
           CAST(SUM(s.INSURANCE_PREMIUM_TAX) AS DECIMAL(20, 2)) AS INSURANCE_PREMIUM_TAX,
           CAST(SUM(s.INSURANCE_PREMIUM_TAX_USD) AS DECIMAL(38, 15)) AS INSURANCE_PREMIUM_TAX_USD,
           CAST(SUM(s.INSURANCE_TAX) AS DECIMAL(20, 2)) AS INSURANCE_TAX,
           CAST(SUM(s.INS_TX_ADD_ORIG) AS DECIMAL(20, 2)) AS INS_TX_ADD_ORIG,
           CAST(SUM(s.INS_TX_ADD_USD) AS DECIMAL(20, 2)) AS INS_TX_ADD_USD,
           CAST(SUM(s.INS_TX_DED_ORIG) AS DECIMAL(20, 2)) AS INS_TX_DED_ORIG,
           CAST(SUM(s.INS_TX_DED_USD) AS DECIMAL(20, 2)) AS INS_TX_DED_USD,
           CAST(SUM(s.INSURANCE_TAX_USD) AS DECIMAL(20, 2)) AS INSURANCE_TAX_USD,
           CAST(SUM(s.LAE) AS DECIMAL(20, 2)) AS LAE,
           CAST(SUM(s.LAE_USD) AS DECIMAL(20, 2)) AS LAE_USD,
           CAST(SUM(s.NETPREMIUM) AS DECIMAL(20, 2)) AS NETPREMIUM,
           CAST(SUM(s.NETPREMIUMUSD) AS DECIMAL(20, 2)) AS NETPREMIUMUSD,
           CAST(SUM(s.PREMIUM) AS DECIMAL(20, 2)) AS PREMIUM,
           CAST(SUM(s.PREMIUMUSD) AS DECIMAL(20, 2)) AS PREMIUMUSD,
           CAST(SUM(s.SHARE_OF_WHOLE_PCT) AS DECIMAL(20, 2)) AS SHARE_OF_WHOLE_PCT,
           CAST(SUM(s.TRANSACTION_AMOUNT) AS DECIMAL(20, 2)) AS TRANSACTION_AMOUNT,
           CAST(SUM(s.TRANSACTION_AMOUNT__USD_) AS DECIMAL(20, 2)) AS TRANSACTION_AMOUNT__USD_,
           CAST(SUM(s.CEDED_TAX_USD) AS DECIMAL(20, 2)) AS CEDED_TAX_USD,
           CAST(SUM(s.CEDED_INS_TAX_ADD_ORIG) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_ADD_ORIG,
           CAST(SUM(s.CEDED_INS_TAX_ADD_USD) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_ADD_USD,
           CAST(SUM(s.CEDED_INS_TAX_DEDUCT_ORIG) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_DEDUCT_ORIG,
           CAST(SUM(s.CEDED_INS_TAX_DEDUCT_USD) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_DEDUCT_USD,
           CAST(SUM(s.CEDED_TAX) AS DECIMAL(20, 2)) AS CEDED_TAX,
           CAST(SUM(s.FEE_INCOME) AS DECIMAL(20, 2)) AS FEE_INCOME,
           CAST(SUM(s.FEE_INCOME_USD) AS DECIMAL(20, 2)) AS FEE_INCOME_USD,
           CAST(SUM(s.FET_DEDUTION) AS DECIMAL(20, 2)) AS FET_DEDUTION,
           CAST(SUM(s.CEDEDNETPREMIUM) AS DECIMAL(20, 2)) AS CEDEDNETPREMIUM,
           CAST(SUM(s.CEDEDNETPREMIUMUSD) AS DECIMAL(20, 2)) AS CEDEDNETPREMIUMUSD,
           CAST(SUM(s.FET_DEDUTION_USD) AS DECIMAL(20, 2)) AS FET_DEDUTION_USD,
           CAST(SUM(s.FUNDS_WH) AS DECIMAL(20, 2)) AS FUNDS_WH,
           CAST(SUM(s.FUNDS_WH_USD) AS DECIMAL(20, 2)) AS FUNDS_WH_USD,
           CAST(SUM(s.CEDED_LAE) AS DECIMAL(20, 2)) AS CEDED_LAE,
           CAST(SUM(s.CEDED_LAE_USD) AS DECIMAL(20, 2)) AS CEDED_LAE_USD,
           CAST(SUM(s.CEDED_PREMIUM_PERCENTAGE) AS DECIMAL(20, 2)) AS CEDED_PREMIUM_PERCENTAGE,
		    CASE
               WHEN source_key IN (3) THEN NULL
               ELSE CAST(0 AS DECIMAL(18, 8))
			END AS SIGN_LN_PCT,
		   	CASE
               WHEN source_key IN (3) THEN NULL
               ELSE CAST(0 AS DECIMAL(18, 8))
           END AS ACTL_SGN_LN_PCT,
		   CASE
               WHEN source_key IN (3) THEN NULL
               ELSE CAST(0 AS DECIMAL(18, 8))
           END AS ACTL_SGN_ORDER_PCT,
		   		    CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS TREATY_CLAWBACK,
		    CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS FAC_CLAWBACK,
		    CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS TREATY_CLAWBACK_USD,
		      CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS FAC_CLAWBACK_USD,
		   		      SUM(CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(GST_TX_ADD_ORIG AS DECIMAL(18, 8))
           END) AS GST_TX_ADD_ORIG,
		         SUM(CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(GST_TX_ADD_USD AS DECIMAL(18, 8))
           END) AS GST_TX_ADD_USD,
		   		 SUM(CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(GST_TX_DED_ORIG AS DECIMAL(18, 8))
           END) AS GST_TX_DED_ORIG,
       	         SUM(CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(GST_TX_DED_USD AS DECIMAL(18, 8))
           END) AS GST_TX_DED_USD,
		          	         CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS CEDED_GST_TX_ADD_ORIG,
		   		          	         CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS CEDED_GST_TX_ADD_USD,
		   		   		          	         CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS CEDED_GST_TX_DEDUCT_ORIG,
		      CASE
               WHEN source_key IN (3) THEN NULL
                 
               ELSE
                   CAST(0 AS DECIMAL(18, 8))
           END AS CEDED_GST_TX_DEDUCT_USD,
           accounting_period_date,
           @p_source_key AS source_key, -- Premium
           0 AS is_procede,             -- Not Procede
           BUSINESSTYPECODE,
           RPTCURR1_CD,
           RPTCURR2_CD,
           RPTCURR1,
           RPTCURR2,
           GD8,
           REINSDESIGNATIONCODE1,
           REINSDESIGNATIONCODE2,
		   AORTA_TRX_ID,
		   POLICY_ACCOUNT_ZIP,
		   FINPRODGROUP,
		   PREM_W_TRIA_ORIG,
		   PREM_W_TRIA_USD,
		   COVERAGE,
		   DARWIN_TRX_ID,
			POLICY_PRODUCT_ID,
			POLICY_TRX_COMMENTS,
			POLICY_TRX_PROCESSOR,
			POLICY_TRX_REASON,
			RESERVEGROUP,
			UND_COMM_RATE,
			FairFax_Worldwide
    FROM
    (
        SELECT K0.DIRECT_MASTER_POLICY AS DIRECT_MSTR_PLCY_OID,
               K0.CEDED_MASTER_POLICY AS CEDED_MSTR_PLCY_OID,
               K0.ACCOUNTED_FROM_DAY AS ACCOUNTED_FROM_DAY__OID,
               K0.ACCOUNTED_TO_DAY AS ACCOUNTED_TO_DAY__OID,
               K0.ACCOUNTING_DAY AS ACCOUNTING_DAY__OID,
               K0.ACCOUNTING_PERIOD_MONTH AS ACCOUNTING_PERIOD_MONTH__,
               K0.ACCUMULATION_SEQUENCE AS ACC_SEQ_OID,
               K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID,
               K0.GROSS_RI AS GROSS_RI_OID,
               K0.JOURNAL_TYPE AS JRNL_OID,
               K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID,
               K0.PARTICIPANT AS PART_OID,
               K0.PAYEE AS PAYEE_OID,
               K0.PREMIUM_FLAG AS PREM_FLG_OID,
               K0.REPORTING_DAY AS REPORTING_DAY__OID,
               K0.REVENUE_CODE AS REV_CD_OID,
               K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID,
               K0.TRANSACTION_TYPE AS TXN_TYPE_OID,
               K0.ORIGINAL_BROKER AS ORIGN_BRKR_OID,
               K0.CLAIM_SECTION AS CLM_SECT_OID,
               K0.TRANSACTION_BRANCH AS TXN_BRCH_OID,
               K0.TRANSACTION_ASSURED AS TRANSACTION_ASSURED_OID,
               K0.TRANSACTION_BROKER AS TRANSACTION_BROKER_OID,
               K0.TRANSACTION_INSURER AS TRANSACTION_INSURER_OID,
               CASE WHEN Source_Key IN (2,3) THEN '24010831' ELSE NULL END as NARRATIVE_OID,
			         K0.ALLOCATION_STATUS AS ALLOC_STATUS_OID,
			   /*Case When Source_Key not in (3) Then NULL
			   ELSE WriteOffSettCurr
			   End As SETTLEMENT_ORIG_CURR_OID,*/
               K0.SETTLEMENT_ORIGINAL_CURRE1 AS SETTLEMENT_ORIG_CURR_OID,
               K0.TRANSACTION_LOB AS TRANSACTION_LOB_OID,
               K0.TRANSACTION_ASLOB AS TRANSACTION_ASLOB_OID,
               K0.TXN_PROD_DEPT_CD AS TXN_PROD_DEPT_CD,
               dept.be_name AS TXN_PROD_DEPT_NM,
               ISNULL(K0.PREALLOCATION_GROUP, '27907336') AS PREALLOCATION_GROUP_OID,
               K0.ADJ_ACCT_PERIOD_MONTH AS ADJ_ACCT_PERIOD_MONTH__OI,
               K0.TRANSACTION_DATE AS TRANSACTION_DATE,
               K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE,
               K0.AUDIT_NBR AS AUDIT_NBR,
               K0.TOTAL_EARNINGS_DAYS AS TOTAL_EARNINGS_DAYS,
               K0.EARNINGS_START_DATE AS EARNINGS_START_DATE,
               K0.EARNINGS_END_DATE AS EARNINGS_END_DATE,
               K0.STATSHEADERSEQ AS STATSHEADERSEQ,
               K0.StatsSecSeq AS StatsSecSeq,
               K0.StatsAmtSeq AS StatsAmtSeq,
               K0.StatsLedgerSeq AS StatsLedgerSeq,
               K0.StatsPostingSeq AS StatsPostingSeq,
               K0.TRANS_DESC AS TRANS_DESC,
               K0.TRANS_REF1 AS TRANS_REF1,
               K0.TRANS_REF2 AS TRANS_REF2,
               K0.SETTL_DUE_DT AS SETTL_DUE_DT,
               K0.TRANSACTIONICPFLAG,
               K0.TRANSACTIONICP,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
										WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE IN ( '7065134', '116839536', '116839541' ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS MISC_EXP,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
									WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE IN ( '7065134', '116839536', '116839541' ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS MISC_EXP_USD,
               SUM(   CASE
			              WHEN K0.source_key = 3 THEN case when K3.REV_CD_CD = 'TAX' AND K0.TXN_PROD_DEPT_CD <> 'C7' then K0.TRANSACTION_AMOUNT else 0 end
                          WHEN CASE
                                   WHEN CASE
											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '613606' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS DIRECT_TAX,
               SUM(case when k0.source_key = 3 then case when K3.REV_CD_CD = 'TAX' then TRANSACTION_AMOUNT__USD_ else 0 end else K0.CLOSED_AMT_ORIG end) AS CLSD_AMT_ORIG,
               SUM(K0.WRITEOFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG,
               SUM(K0.WRITEOFF_AMT_SETT) AS WRITEOFFAMTSETT,
               SUM(K0.WRITEOFF_AMT_USD) AS WRITE_OFF_AMT_USD,

               SUM(K0.CLOSED_AMT_ORIG * K0.FINANCIALS_EXCHANGE_RATE) AS CLSD_AMT_USD,
               SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD,
               SUM(K0.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG,
               --0 AS TOT_ALLOC_AMT_USD,
               SUM(K0.TOT_ALLOC_AMT_ORIG * K0.FINANCIALS_EXCHANGE_RATE) AS TOT_ALLOC_AMT_USD,
               SUM(   CASE
			              WHEN K0.source_key = 3 then case when K3.REV_CD_CD = 'TAX' AND K0.TXN_PROD_DEPT_CD <> 'C7' then K0.TRANSACTION_AMOUNT__USD_ else 0 end
                          WHEN CASE
                                   WHEN CASE
											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '613606' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS DIRECT_TAX_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065129' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_FUNDS_WH,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065129' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_FUNDS_WH_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065144' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_RNDNG_ERR,
               -- ACQUISITIONCOST
               --it was proving too difficult to unpick the logic for this field and apply it by source so attempting
               -- to put the source check before the calculation. RMG 28/01/2021
CASE WHEN @p_source_key = 2 THEN (
  SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
	                                                              THEN 0
                                                              WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
	                                                              THEN 0
															  WHEN K3.REV_CD_CD='TPA' -- TPA Fee not to be included in Acquisition Costs
																THEN 0
															  /* Gray added*/
                                                              WHEN K0.REVENUE_CODE IN ('281033192','281033212','281033217','281033222','281033227') -- GLD,GLE,GLI,GLO,GSC	
																THEN 0
                                                              WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                              THEN 1
                                                              WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                              AND K0.REVENUE_CODE IN (
                                                              '119186036', -- Program Management Commission 	PRG
                                                              '148309856' -- Management Fee Payable        	MGT
                                                             
                                                              ) THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GROSS_RI = '486622'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.REVENUE_CODE NOT IN (
                                                              '7065134',
                                                              '116839536',
                                                              '116839541' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1
                                             THEN K0.TRANSACTION_AMOUNT
                                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END ))
  ELSE (


               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD = 'BRK'
                                                 AND @p_source_key = 13 --	Brokerage	BRK
                      THEN
                                                1 
												WHEN K3.REV_CD_CD = 'COM'
                                                 AND @p_source_key = 12 --	Brokerage	COM=ACQUISITIONCOST for Vault
                      THEN
                                                1

                                            WHEN K3.REV_CD_CD = 'GBD' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_CD = 'GSA' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.ACCUMULATION_SEQUENCE = '264927' THEN
                                                1
                                            WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                 AND K3.REV_CD_CD IN (   'PRG', -- Program Management Commission 	PRG
                                                                         'MGT', -- Management Fee Payable        	MGT
                                                                         'CH',  -- Charges CH
                                                                         'SP',  -- Special Charges SP
                                                                         'ST'   -- Stamp Duty ST
                                                                     ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K3.REV_CD_CD NOT IN ( 'MDD', 'MDN', 'MUE' ) THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) 
                  ) END AS ACQUISITIONCOST,
               -- acq cost usd

CASE WHEN @p_source_key = 2 THEN (
          SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
		                                                          THEN 0
                                                              WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
	                                                              THEN 0
															  WHEN K3.REV_CD_CD='TPA' -- TPA Fee not to be included in Acquisition Costs
																THEN 0
															  /* Gray added*/
                                                              WHEN K0.REVENUE_CODE IN ('281033192','281033212','281033217','281033222','281033227') -- GLD,GLE,GLI,GLO,GSC	
																THEN 0
                                                              WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                              THEN 1
                                                              WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                              AND K0.REVENUE_CODE IN (
                                                              '119186036', -- Program Management Commission 	PRG
                                                              '148309856' -- Management Fee Payable        	MGT
                                                              
                                                              ) THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GROSS_RI = '486622'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.REVENUE_CODE NOT IN (
                                                              '7065134',
                                                              '116839536',
                                                              '116839541' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1
                                             THEN K0.TRANSACTION_AMOUNT__USD_
                                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END))
     ELSE (
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD = 'BRK'
                                                 AND @p_source_key = 13 --	Brokerage	BRK
                      THEN
                                                1
												WHEN K3.REV_CD_CD = 'COM'
                                                 AND @p_source_key = 12 --	Brokerage	COM=ACQUISITIONCOST for Vault
                      THEN
                                                1

                                            WHEN K3.REV_CD_CD = 'GBD' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_CD = 'GSA' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.ACCUMULATION_SEQUENCE = '264927' THEN
                                                1
                                            WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                 AND K3.REV_CD_CD IN (   'PRG', -- Program Management Commission 	PRG
                                                                         'MGT', -- Management Fee Payable        	MGT
                                                                         'CH',  -- Charges CH
                                                                         'SP',  -- Special Charges SP
                                                                         'ST'   -- Stamp Duty ST
                                                                     ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K3.REV_CD_CD NOT IN ( 'MDD', 'MDN', 'MUE' ) THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  )) END AS ACQUISITION_COST_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613551' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AWAC_RI_OVERRIDE,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613551' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AWAC_RI_OVERRIDE_USD,
               -- BROKERAGE USD
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'BRK', -- BROKERAGE BRK (be_id 613181)
                                                                     'NCB', -- Non-Ceded Brokerage Commission	NCB (be_id 125080361)
                                                                     'MGT', -- Management Fee Payable        	MGT (be_id 148309856)
                                                                     'PRG'  -- Program Management Commission 	PRG (be_id 119186036)
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS BROKERAGEUSD,
               -- ceded acquisition cost
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.ACCUMULATION_SEQUENCE = '264927' THEN
                                                1
                                            WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                 AND K0.REVENUE_CODE IN (   '119186036', -- Program Management Commission 	PRG
                                                                            '148309856'  -- Management Fee Payable        	MGT

                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K0.REVENUE_CODE NOT IN ( '7065134', '116839536',
                                                                                          '116839541'
                                                                                        ) THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_ACQUISITION_COST,
               -- ceded acquisition cost usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.ACCUMULATION_SEQUENCE = '264927' THEN
                                                1
                                            WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
                                                 AND K0.REVENUE_CODE IN (   '119186036', -- Program Management Commission 	PRG
                                                                            '148309856'  -- Management Fee Payable        	MGT

                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K0.REVENUE_CODE NOT IN ( '7065134', '116839536',
                                                                                          '116839541'
                                                                                        ) THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_ACQUISITION_COST_US,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613551' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_AWAC_RI_OVERRIDE,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613551' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_AWAC_RI_OVERRRIDE_U,
               -- CEDED BROKERAGE
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'BRK', -- BROKERAGE BRK (be_id 613181)
                                                                     'NCB', -- Non-Ceded Brokerage Commission	NCB (be_id 125080361)
                                                                     'MGT', -- Management Fee Payable        	MGT (be_id 148309856)
                                                                     'PRG'  -- Program Management Commission 	PRG (be_id 119186036)
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_BROKERAGE,
               -- CEDED BROKERAGE USD
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'BRK', -- BROKERAGE BRK (be_id 613181)
                                                                     'NCB', -- Non-Ceded Brokerage Commission	NCB (be_id 125080361)
                                                                     'MGT', -- Management Fee Payable        	MGT (be_id 148309856)
                                                                     'PRG'  -- Program Management Commission 	PRG (be_id 119186036)
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_BROKERAGE_USD,
               -- edw commission ceded
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'COM',  --Commission COM (be_id 613366)
                                                                     'COM1', --Commission1 COM1 (be_id 287622037)
                                                                     'COM2', --Commission2 COM2 (be_id 287622047)
                                                                     'COM3', --Commission3 COM3 (be_id 287622052)
                                                                     'COM4', --Commission4 COM4 (be_id 287622057)
                                                                     'LIO',  -- Lead Insurer Outward Deduction LIO (be_id 162103260)	
                                                                     'CBR'   --  Ceded Brokerage CBR   (be_id 125080351)          	
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_COMMISSION,
               -- edw commission ceded usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'COM',  --Commission COM (be_id 613366)
                                                                     'COM1', --Commission1 COM1 (be_id 287622037)
                                                                     'COM2', --Commission2 COM2 (be_id 287622047)
                                                                     'COM3', --Commission3 COM3 (be_id 287622052)
                                                                     'COM4', --Commission4 COM4 (be_id 287622057)
                                                                     'LIO',  -- Lead Insurer Outward Deduction LIO (be_id 162103260)	
                                                                     'CBR'   --  Ceded Brokerage CBR   (be_id 125080351)          	
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_COMMISSION_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486622' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486660' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K0.REVENUE_CODE != '613531' THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AUTH_CLM_PD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486618' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486660' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AUTH_CLM_PD_RI,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486618' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486660' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AUTH_CLM_PD_RIUSD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486622' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486660' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               CASE
                                                   WHEN CASE
                                                            WHEN K0.REVENUE_CODE != '613531' THEN
                                                                1
                                                            ELSE
                                                                0
                                                        END = 1 THEN
                                                       1
                                               END
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS AUTH_CLM_PD_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613186' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_COMMISSION,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613186' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_COMMISSION_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN CASE
                                                     WHEN K0.REVENUE_CODE IN ( '613376', '613606', '613521' ) THEN
                                                         1
                                                     ELSE
                                                         0
                                                 END = 1 THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INSURANCE_TAX,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN CASE
                                                     WHEN K0.REVENUE_CODE IN ( '613376', '613521', '613606' ) THEN
                                                         1
                                                     ELSE
                                                         0
                                                 END = 1 THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INSURANCE_TAX__USD_,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613521' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS PREMIUM_TAX,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613521' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS PREMIUM_TAX_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065144' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS RNDNG_ERR,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065144' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS RNDNG_ERR_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065124' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_FEE_INCOME,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065124' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_FEE_INCOME_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613376' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_FET_DED,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613376' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_FET_DED_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE IN ( '7065134', '116839536', '116839541' ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_MISC_EXP,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE IN ( '7065134', '116839536', '116839541' ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_MISC_EXP_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613521' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_PREM_TAX_AS_DED,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613521' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_PREM_TAX_DED_USD,
               SUM(K0.TOT_UNALLOCATED_ORIG) AS TOT_UNALLOCATED_ORIG,
               SUM(K0.TOT_UNALLOCATED_USD) AS TOT_UNALLOCATED_USD,
               -- BROKERAGE
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'BRK', -- BROKERAGE BRK (be_id 613181)
                                                                     'NCB', -- Non-Ceded Brokerage Commission	NCB (be_id 125080361)
                                                                     'MGT', -- Management Fee Payable        	MGT (be_id 148309856)
                                                                     'PRG'  -- Program Management Commission 	PRG (be_id 119186036)
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS BROKERAGE,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065144' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDING_RNDNG_ERR_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.PREMIUM_FLAG = '486793' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDEDPREMIUM,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.PREMIUM_FLAG = '486793' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDEDPREMIUMUSD,
               -- edw commission
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'COM',  --Commission COM (be_id 613366)
                                                                     'COM1', --Commission1 COM (be_id 287622037)
                                                                     'COM2', --Commission2 COM (be_id 287622047)
                                                                     'COM3', --Commission3 COM (be_id 287622052)
                                                                     'COM4', --Commission4 COM (be_id 287622057)
                                                                     'LIO',  -- Lead Insurer Outward Deduction LIO (be_id 162103260)	
                                                                     'LIN'   -- Lead Insurer Inwards Addition LIN (be_id 162103235)	
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS COMMISION,
               -- edw commission usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_CD IN (   'COM',  --Commission COM (be_id 613366)
                                                                     'COM1', --Commission1 COM (be_id 287622037)
                                                                     'COM2', --Commission2 COM (be_id 287622047)
                                                                     'COM3', --Commission3 COM (be_id 287622052)
                                                                     'COM4', --Commission4 COM (be_id 287622057)
                                                                     'LIO',  -- Lead Insurer Outward Deduction LIO (be_id 162103260)	
                                                                     'LIN'   -- Lead Insurer Inwards Addition LIN (be_id 162103235)	
                                                                 ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS COMMISSIONUSD,
               SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE,
               -- IPT
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE IN (   '613526',   -- IPT
                                                                        '137052486' -- SWZ
                                                                    ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INSURANCE_PREMIUM_TAX,
               -- IPT USD
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE IN (   '613526',   -- IPT
                                                                        '137052486' -- SWZ
                                                                    ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INSURANCE_PREMIUM_TAX_USD,
               SUM(   CASE 
			              WHEN K0.source_key = 3 then case when K3.REV_CD_CD = 'SUR' then K0.TRANSACTION_AMOUNT else 0 end
                          WHEN CASE
                                   WHEN CASE
                                            WHEN CASE
													WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
														0
                                                     WHEN K0.REVENUE_CODE IN ( '613376', '613521', '613606' ) THEN
                                                         1
                                                     ELSE
                                                         0
                                                 END = 1 THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INSURANCE_TAX,
               -- ins tax add
               SUM(   CASE
			              WHEN K0.source_key = 3 then case when K3.REV_CD_CD = 'TAX' AND K0.TXN_PROD_DEPT_CD = 'C7' then K0.TRANSACTION_AMOUNT else 0 end
                          WHEN CASE
                                   WHEN CASE
											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '162103235' -- EXCLUDE Lead Insurer Inwards Addition LIN
                      THEN
                                                0
                                
                                /* START Added by RMG 28/01/2021 */
															  --WHEN K0.source_key = 2 then case WHEN K3.REV_CD_CD IN ('FSL','TRR') -- exclude fsl and trr
															  --THEN 0 END
                                /* END Added by RMG 28/01/2021 */
								/*CDA 06/09/2021 Refactor Bit of logic above*/
											WHEN 
												CASE WHEN K0.source_key = 2 THEN 
													CASE WHEN K3.REV_CD_CD IN ('FSL','TRR') THEN 0 
													END 
												END=1 THEN 1
								/*END CDA 06/09/2021 Refactor Bit of logic*/

                                            WHEN K3.REV_CD_GROUPING = '489822' -- addition
                      THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INS_TX_ADD_ORIG,
               -- ins tax add usd
               SUM(   CASE
			              WHEN K0.source_key = 3 then case when K3.REV_CD_CD = 'TAX' AND K0.TXN_PROD_DEPT_CD = 'C7' then K0.TRANSACTION_AMOUNT__USD_ else 0 end
                          WHEN CASE
                                   WHEN CASE
											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '162103235' -- EXCLUDE Lead Insurer Inwards Addition LIN
                      THEN
                                                0

                                /* START Added by RMG 28/01/2021 */
															  --WHEN K0.source_key = 2 then case WHEN K3.REV_CD_CD IN ('FSL','TRR') -- exclude fsl and trr
															  --THEN 0 END
                                /* END Added by RMG 28/01/2021 */
								/*CDA 06/09/2021 Refactor Bit of logic above*/
											WHEN 
												CASE WHEN K0.source_key = 2 THEN 
													CASE WHEN K3.REV_CD_CD IN ('FSL','TRR') THEN 0 
													END 
												END=1 THEN 1
								/*END CDA 06/09/2021 Refactor Bit of logic*/

                                            WHEN K3.REV_CD_GROUPING = '489822' -- addition
                      THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INS_TX_ADD_USD,
               -- ins tax ded
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_GROUPING = '489818' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INS_TX_DED_ORIG,
               -- ins tax ded usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
										WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_GROUPING = '489818' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INS_TX_DED_USD,
               SUM(   CASE
			              WHEN K0.source_key = 3 then case when K3.REV_CD_CD = 'SUR' then K0.TRANSACTION_AMOUNT__USD_ else 0 end
                          WHEN CASE
                                   WHEN CASE
                                            WHEN CASE
												WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                                     WHEN K0.REVENUE_CODE IN ( '613521', '613606', '613376' ) THEN
                                                         1
                                                     ELSE
                                                         0
                                                 END = 1 THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS INSURANCE_TAX_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613531' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS LAE,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613531' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS LAE_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486622' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
													 WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN --Exclude hk taxes
                                                        0
                                                    WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD != 'DC' THEN --Exclude Discount
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS NETPREMIUM,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486622' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
													 WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN --Exclude hk taxes
                                                        0
                                                    WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD != 'DC' THEN --Exclude Discount
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS NETPREMIUMUSD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN K3.REV_CD_CD IN ( 'FSL') THEN
                                       1
                                   WHEN CASE
                                            WHEN K0.PREMIUM_FLAG = '486793' THEN --Premium
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS PREMIUM,
               SUM(   CASE
                          WHEN CASE
                                   WHEN K3.REV_CD_CD IN ( 'FSL') THEN
                                       1
                                   WHEN CASE
                                            WHEN K0.PREMIUM_FLAG = '486793' THEN --Premium
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS PREMIUMUSD,
               SUM(K0.SHARE_OF_WHOLE_PERCENT) AS SHARE_OF_WHOLE_PCT,
               SUM(K0.TRANSACTION_AMOUNT) AS TRANSACTION_AMOUNT,
               SUM(K0.TRANSACTION_AMOUNT__USD_) AS TRANSACTION_AMOUNT__USD_,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613606' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_TAX_USD,
               -- ceded ins tax add
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                1
                                            WHEN K3.REV_CD_GROUPING = '489822' -- addition
                      THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INS_TAX_ADD_ORIG,
               -- ceded ins tax add usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                1
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                1
                                            WHEN K3.REV_CD_GROUPING = '489822' -- addition
                      THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INS_TAX_ADD_USD,
               -- ceded ins tax ded
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_GROUPING = '489818' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INS_TAX_DEDUCT_ORIG,
               -- ceded ins tax ded usd
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
                      THEN
                                                0
                                            WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
                      THEN
                                                0
                                            WHEN K3.REV_CD_GROUPING = '489818' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_INS_TAX_DEDUCT_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613606' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_TAX,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            /* START Added by RMG 28/01/2021 */
                                            WHEN K0.source_key = 2 then case WHEN K0.REVENUE_CODE = '7065124'
															                                               THEN 1 ELSE 0 END
                                            /* END Added by RMG 28/01/2021 */

											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0

                                            WHEN K3.REV_CD_CD in ('FEE','HNDFEE','MCFEE','ADF') THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FEE_INCOME,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            /* START Added by RMG 28/01/2021 */
                                            WHEN K0.source_key = 2 then case WHEN K0.REVENUE_CODE = '7065124'
															                                               THEN 1 ELSE 0 END
                                            /* END Added by RMG 28/01/2021 */

											WHEN K3.REV_CD_CD IN ('TAX','FEE','SDY','HKL') AND @p_source_key=7 THEN
                                                0
                                            WHEN K3.REV_CD_CD in ('FEE','HNDFEE','MCFEE','ADF') THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FEE_INCOME_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613376' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FET_DEDUTION,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486618' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD != 'DC' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDEDNETPREMIUM,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.GROSS_RI = '486618' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.JOURNAL_TYPE = '486656'
                                                         AND K3.REV_CD_CD != 'DC' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDEDNETPREMIUMUSD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613376' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FET_DEDUTION_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065129' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FUNDS_WH,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '7065129' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS FUNDS_WH_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613531' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_LAE,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K0.REVENUE_CODE = '613531' THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_LAE_USD,
               SUM(K0.CEDED_PREMIUM_PERCENTAGE) AS CEDED_PREMIUM_PERCENTAGE,
               -- tq
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489822'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                          /* START Added by RMG 28/01/2021 */
                                                                          ,'281033212',	'281033217', '281033227'
                                                                          /* END Added by RMG 28/01/2021 */

                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS GST_TX_ADD_ORIG,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489822'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                          /* START Added by RMG 28/01/2021 */
                                                                          ,'281033212',	'281033217', '281033227'
                                                                          /* END Added by RMG 28/01/2021 */
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS GST_TX_ADD_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489818'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                          /* START Added by RMG 28/01/2021 */
                                                                          ,'281033192', '281033222' 
                                                                          /* END Added by RMG 28/01/2021 */
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS GST_TX_DED_ORIG,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489818'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                          /* START Added by RMG 28/01/2021 */
                                                                          ,'281033192', '281033222' 
                                                                          /* END Added by RMG 28/01/2021 */
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486622' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS GST_TX_DED_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489822'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_GST_TX_ADD_ORIG,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489822'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_GST_TX_ADD_USD,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489818'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_GST_TX_DEDUCT_ORIG,
               SUM(   CASE
                          WHEN CASE
                                   WHEN CASE
                                            WHEN K3.REV_CD_GROUPING = '489818'
                                                 AND K0.REVENUE_CODE IN ( '121675051', '121675066', '121675071',
                                                                          '121675076', '125390426'
                                                                        ) THEN
                                                1
                                            ELSE
                                                0
                                        END = 1 THEN
                                       CASE
                                           WHEN CASE
                                                    WHEN K0.GROSS_RI = '486618' THEN
                                                        1
                                                    ELSE
                                                        0
                                                END = 1 THEN
                                               1
                                       END
                               END = 1 THEN
                              K0.TRANSACTION_AMOUNT__USD_
                          ELSE
                              CASE
                                  WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL THEN
                                      NULL
                                  ELSE
                                      0
                              END
                      END
                  ) AS CEDED_GST_TX_DEDUCT_USD,
               mtap.accounting_period_date AS accounting_period_date,
               K0.BUSINESSTYPECODE,
               K0.source_key,
               K0.reporting_currency_code_1 AS RPTCURR1_CD,
               K0.reporting_currency_code_2 AS RPTCURR2_CD,
               K0.reporting_currency_rate_1 AS RPTCURR1,
               K0.reporting_currency_rate_2 AS RPTCURR2,
               K0.audit_number,
               K0.GD8,
               K0.REINSDESIGNATIONCODE1,
               K0.REINSDESIGNATIONCODE2,
			   -- New Dragon Fields, added on 11/21/2019
				K0.AORTA_TRX_ID,
				K0.POLICY_ACCOUNT_ZIP,
				K0.FINPRODGROUP,
				K0.PREM_W_TRIA_ORIG,
				K0.PREM_W_TRIA_USD,
				K0.COVERAGE,
				K0.DARWIN_TRX_ID,
				K0.POLICY_PRODUCT_ID,
				K0.POLICY_TRX_COMMENTS,
				K0.POLICY_TRX_PROCESSOR,
				K0.POLICY_TRX_REASON,
				K0.RESERVEGROUP,
				K0.UND_COMM_RATE,
				K0.FairFax_Worldwide

        FROM EDW_PREPROD.edw2.tds_direct_underwriting (NOLOCK) AS K0
            JOIN EDW_PREPROD..MAP_REVENUE_CODE_EDW (NOLOCK) AS K3
                ON K0.REVENUE_CODE = K3.BE_ID
            JOIN EDW_PREPROD..accounting_periods mtap
                ON K0.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
            LEFT JOIN EDW_PREPROD.cognos.att_prod_dept dept
                ON K0.TXN_PROD_DEPT_CD = dept.prod_dept_cd COLLATE DATABASE_DEFAULT
        WHERE 1 = 1
              AND K0.source_key = @p_source_key
              AND K3.START_DATE <= GETDATE()
              AND K3.END_DATE > GETDATE()
              AND dept.start_date <= GETDATE()
              AND dept.end_date > GETDATE()
              AND K0.AUDIT_NBR IN
                  (
                      SELECT audit_number FROM #missing_rs_audit_numbers
                  )
              AND mtap.accounting_period_date >=
              (
                  SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager
              )
        GROUP BY K0.DIRECT_MASTER_POLICY,
                 K0.CEDED_MASTER_POLICY,
                 K0.ACCOUNTED_FROM_DAY,
                 K0.ACCOUNTED_TO_DAY,
                 K0.ACCOUNTING_DAY,
                 K0.ACCOUNTING_PERIOD_MONTH,
                 K0.ACCUMULATION_SEQUENCE,
                 K0.ENTRY_DATE_DAY,
                 K0.GROSS_RI,
                 K0.JOURNAL_TYPE,
                 K0.ORIG_ORIGINAL_CURRENCY,
                 K0.PARTICIPANT,
                 K0.PAYEE,
                 K0.PREMIUM_FLAG,
                 K0.REPORTING_DAY,
                 K0.REVENUE_CODE,
                 K0.TRANSACTION_DATE_DAY,
                 K0.TRANSACTION_TYPE,
                 K0.ORIGINAL_BROKER,
                 K0.CLAIM_SECTION,
                 K0.TRANSACTION_BRANCH,
                 K0.TRANSACTION_ASSURED,
                 K0.TRANSACTION_BROKER,
                 K0.TRANSACTION_INSURER,
                 K0.ALLOCATION_STATUS,
                 K0.TRANSACTION_LOB,
                 K0.SETTLEMENT_ORIGINAL_CURRE1,
                 K0.TRANSACTION_ASLOB,
                 K0.TXN_PROD_DEPT_CD,
                 dept.be_name,
                 K0.PREALLOCATION_GROUP,
                 K0.ADJ_ACCT_PERIOD_MONTH,
                 K0.TRANSACTION_DATE,
                 K0.TRANSACTION_REFERENCE,
                 K0.AUDIT_NBR,
                 K0.TOTAL_EARNINGS_DAYS,
                 K0.EARNINGS_START_DATE,
                 K0.EARNINGS_END_DATE,
                 K0.STATSHEADERSEQ,
                 K0.StatsSecSeq,
                 K0.StatsAmtSeq,
                 K0.StatsLedgerSeq,
                 K0.StatsPostingSeq,
                 K0.TRANS_DESC,
                 K0.TRANS_REF1,
                 K0.TRANS_REF2,
                 K0.SETTL_DUE_DT,
                 mtap.accounting_period_date,
                 K0.TRANSACTIONICPFLAG,
                 K0.TRANSACTIONICP,
                 K0.BUSINESSTYPECODE,
                 K0.source_key,
                 K0.reporting_currency_code_1,
                 K0.reporting_currency_code_2,
                 K0.reporting_currency_rate_1,
                 K0.reporting_currency_rate_2,
                 K0.audit_number,
                 K0.GD8,
                 K0.REINSDESIGNATIONCODE1,
                 K0.REINSDESIGNATIONCODE2,
				 -- New Dragon Fields, added on 11/21/2019
				K0.AORTA_TRX_ID,
				K0.POLICY_ACCOUNT_ZIP,
				k0.FINPRODGROUP,
				K0.PREM_W_TRIA_ORIG,
				K0.PREM_W_TRIA_USD,
				K0.COVERAGE,
				K0.DARWIN_TRX_ID,
				K0.POLICY_PRODUCT_ID,
				K0.POLICY_TRX_COMMENTS,
				K0.POLICY_TRX_PROCESSOR,
				K0.POLICY_TRX_REASON,
				K0.RESERVEGROUP,
				K0.UND_COMM_RATE,
				K0.FairFax_Worldwide
    ) AS s
    GROUP BY DIRECT_MSTR_PLCY_OID,
             CEDED_MSTR_PLCY_OID,
             ACCOUNTED_FROM_DAY__OID,
             ACCOUNTED_TO_DAY__OID,
             ACCOUNTING_DAY__OID,
             ACCOUNTING_PERIOD_MONTH__,
             ACC_SEQ_OID,
             ENTRY_DATE_DAY__OID,
             GROSS_RI_OID,
             JRNL_OID,
             ORIG_ORIG_CURR_OID,
             PART_OID,
             PAYEE_OID,
             PREM_FLG_OID,
             REPORTING_DAY__OID,
             REV_CD_OID,
             TRANSACTION_DATE_DAY__OID,
             TXN_TYPE_OID,
             ORIGN_BRKR_OID,
             CLM_SECT_OID,
             TXN_BRCH_OID,
             TRANSACTION_ASSURED_OID,
             TRANSACTION_BROKER_OID,
             TRANSACTION_INSURER_OID,
             NARRATIVE_OID,
             ALLOC_STATUS_OID,
             SETTLEMENT_ORIG_CURR_OID,
             TRANSACTION_LOB_OID,
             TRANSACTION_ASLOB_OID,
             TXN_PROD_DEPT_CD,
             TXN_PROD_DEPT_NM,
             PREALLOCATION_GROUP_OID,
             ADJ_ACCT_PERIOD_MONTH__OI,
             TRANSACTION_DATE,
             TRANSACTION_REFERENCE,
             CASE
                 WHEN source_key IN ( 5, 6, 7, 8, 9, 10, 11, 13,3 ) THEN
                     s.audit_number
                 ELSE
                     CAST(s.AUDIT_NBR AS VARCHAR(255))
             END,
             TOTAL_EARNINGS_DAYS,
             EARNINGS_START_DATE,
             EARNINGS_END_DATE,
             STATSHEADERSEQ,
             StatsSecSeq,
             StatsAmtSeq,
             StatsLedgerSeq,
             StatsPostingSeq,
             TRANS_DESC,
             TRANS_REF1,
             TRANS_REF2,
             SETTL_DUE_DT,
             TRANSACTIONICPFLAG,
             TRANSACTIONICP,
             accounting_period_date,
             BUSINESSTYPECODE,
             source_key,
             RPTCURR1_CD,
             RPTCURR2_CD,
             RPTCURR1,
             RPTCURR2,
             GD8,
             REINSDESIGNATIONCODE1,
             REINSDESIGNATIONCODE2,
			 -- New Dragon Fields, added on 11/21/2019
			 	AORTA_TRX_ID,
				POLICY_ACCOUNT_ZIP,
				FINPRODGROUP,
				PREM_W_TRIA_ORIG,
				PREM_W_TRIA_USD,
				COVERAGE,
				DARWIN_TRX_ID,
				POLICY_PRODUCT_ID,
				POLICY_TRX_COMMENTS,
				POLICY_TRX_PROCESSOR,
				POLICY_TRX_REASON,
				RESERVEGROUP,
				UND_COMM_RATE,
				FairFax_Worldwide
	
    OPTION (MAXDOP 4);

	IF @p_source_key = 1 
	BEGIN 
		-- 1. Openbox specific fields
		UPDATE RSDU
		SET
			RSDU.SECTION_STATUS = S.SectionStatus,
			RSDU.NARRATIVE_OID = '24010831',
			RSDU.SIGN_LN_PCT = TDS.SIGN_LN_PCT,
			RSDU.ACTL_SGN_LN_PCT = TDS.ACTL_SGN_LN_PCT,
			RSDU.ACTL_SGN_ORDER_PCT = TDS.ACTL_SGN_ORDER_PCT,
			RSDU.PREMIUM_TYPE = CASE WHEN TDS.ACTL_SGN_LN_PCT IS NOT NULL
                                    THEN 'S'
                                    WHEN TDS.ACTL_SGN_LN_PCT IS NULL
                                    THEN 'E'
                                    ELSE 'Unknown'
                                END
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSDU
			INNER JOIN EDW_Staging.openbox.TDS_Financials TDS ON RSDU.AUDIT_NBR COLLATE DATABASE_DEFAULT= TDS.AuditNumber
			LEFT JOIN EDW_Staging.openbox.SectionDetail SD ON TDS.PolicySectionDetailCode = SD.SectionDetailCode
			LEFT JOIN EDW_Staging.openbox.Section S ON SD.SectionCode = S.SectionCode
		WHERE RSDU.AUDIT_NBR IN (SELECT audit_number FROM #missing_rs_audit_numbers)

		-- 2. Openbox specific calculation of transaction
		UPDATE RSDU
		SET
			RSDU.MISC_EXP = CASE WHEN TDS.TransactionTypeGroup = 'MISCELLANEOUS'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.MISC_EXP_USD = CAST(	CASE WHEN TDS.TransactionTypeGroup = 'MISCELLANEOUS'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money),
			RSDU.DIRECT_TAX = CASE WHEN TDS.TransactionTypeGroup = 'TAX'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.DIRECT_TAX_USD = CAST(	CASE WHEN TDS.TransactionTypeGroup = 'TAX'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money),
			RSDU.BROKERAGE = CASE WHEN TDS.TransactionTypeGroup = 'BROKERAGE'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.BROKERAGEUSD = CAST(	CASE WHEN TDS.TransactionTypeGroup = 'BROKERAGE'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money),
			RSDU.COMMISION = CASE WHEN TDS.TransactionTypeGroup = 'COMMISSION'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.COMMISSIONUSD = CAST(	CASE WHEN TDS.TransactionTypeGroup = 'COMMISSION'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money),
			RSDU.PREMIUM = CASE WHEN TDS.PremiumFlag = 'Y'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.PREMIUMUSD = CAST(	CASE WHEN TDS.PremiumFlag = 'Y'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money),
			RSDU.FEE_INCOME = CASE WHEN TDS.TransactionTypeGroup = 'FEE'
									THEN RSDU.TRANSACTION_AMOUNT
                                    ELSE 0.00
                             END,
			RSDU.FEE_INCOME_USD = CAST(	CASE WHEN TDS.TransactionTypeGroup = 'FEE'
											THEN TDS.TransactionAmountUSD
											ELSE 0.00
										END AS Money)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSDU
			INNER JOIN EDW_Staging.openbox.TDS_Financials TDS ON RSDU.AUDIT_NBR COLLATE DATABASE_DEFAULT = TDS.AuditNumber
		WHERE RSDU.AUDIT_NBR IN (SELECT audit_number FROM #missing_rs_audit_numbers)
	END

    /*Collect values for the etl_contoller:*/
    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();

    /*Log the process to the etl_controller table:*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);

    SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pn_max_external_event_id = @vn_max_external_event_id,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_processed_event_id;

    COMMIT TRANSACTION;

--ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT


END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    /*Log the process to the etl_controller table:*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SET @vn_error = ERROR_NUMBER();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    SET @vs_user_message
        = 'Error: Loading ' + @vs_process_name + ' data between event range '
          + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0') + ' and '
          + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_processed_event_id;

    /*Log the error into the error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact DB-DW';

    /*Still need to raise the Error back to SQL Agent*/
    SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();
    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;

