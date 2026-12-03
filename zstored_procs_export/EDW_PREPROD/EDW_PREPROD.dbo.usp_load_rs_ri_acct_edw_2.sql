-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_ri_acct_edw_2


	/*****************************************************************************************************************************
	**		Name			: usp_load_rs_ri_acct_edw_2
	**		Desc			: Load TIRS data into RS_RI_ACCT
	**		Stored Procede	: usp_load_rs_ri_acct_edw_2
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2024-09-18	Kanagavel A		Source key filter is added in RS_RI_ACCT update to avoid changing OB transactions 
	******************************************************************************************************************************/
	

CREATE PROCEDURE [dbo].[usp_load_rs_ri_acct_edw_2]
    (
      @p_source_key TINYINT
    )
AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
        
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  

    BEGIN TRY  
        BEGIN TRANSACTION;  

        --DECLARE @p_source_key TINYINT = 1
		/*
        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';
		*/
        --DROP TABLE #missing_rs_audit_numbers

		--list the new audit numbers to load into RSRIA
        SELECT DISTINCT TDS.audit_number
        INTO #missing_rs_audit_numbers_for_update
        FROM 
			EDW_PREPROD.edw2.tds_ri_acct TDS LEFT OUTER JOIN
			EDW_PREPROD.WHSUSR.rs_ri_acct RSC ON 
				TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
        WHERE 
			TDS.source_key = 4--@p_source_key
            --AND TDS.insert_datetime > GETDATE() - 14 -- {} uncomment line for UAT
			AND rsc.source_key IS NULL

      --SELECT * FROM #missing_rs_audit_numbers_for_update

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers_for_update (audit_number);
		
		--before inserting new records, see if the records we have in EDW_PREPROD.[edw2].tds_ri_acct match existing EDW_PREPROD.[WHSUSR].[RS_RI_ACCT] records
		UPDATE rsria
		SET rsria.audit_number = tds.audit_number
		FROM EDW_PREPROD.[edw2].tds_ri_acct tds
		JOIN EDW_PREPROD.[WHSUSR].[RS_RI_ACCT] rsria
		ON 1 = 1
		AND tds.CONTRACT_OID = rsria.CONTRACT_OID
		AND tds.DOCUMENT_NUMBER = rsria.DOCUMENT_NUMBER
      --AND tds.INVOICE_NUMBER = rsria.INVOICE_NUMBER  -- this can change at source over time... Which means if it does change at source, we assume a new record and insert it...
		                                               -- we don't use it in our composite key though...
													   -- So do we allow historical records to get duplicated? No
													   -- Do we try to update historical records so they get the new INVOICE_NUMBER?
													   -- I am going to say INVOICE_NUMBER is not really used, so we don't care if it changes at source,
													   -- we're not going to update historical records.
													   -- So exclude this condition from our JOIN to UPDATE existing records.
		AND tds.BYLINE_KEY = rsria.BYLINE_KEY  -- BYLINE_KEY is unique for TIRS data
		WHERE tds.source_key = 4
		AND rsria.audit_number IS NULL
		AND tds.audit_number IN (SELECT DISTINCT audit_number FROM #missing_rs_audit_numbers_for_update)

		--list the new audit numbers to load into RSDC--
        SELECT DISTINCT TDS.audit_number
        INTO #missing_rs_audit_numbers
        FROM 
			EDW_PREPROD.edw2.tds_ri_acct TDS LEFT OUTER JOIN
			EDW_PREPROD.WHSUSR.rs_ri_acct RSC ON 
				TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
        WHERE 
			TDS.source_key = @p_source_key
            --AND TDS.insert_datetime > GETDATE() - 14 -- {} uncomment line for UAT
			AND rsc.source_key IS NULL

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers (audit_number);

        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
           ([CONTRACT_OID]
           ,[CRTD_TIRS_ACCT_USR_OID]
           ,[LST_MOD_TIRS_ACCT_USR_OID]
           ,[PERM_TIRS_ACCT_USR_OID]
           ,[TIRS_ACCT_DOC_TYP_OID]
           ,[TIRS_ACCT_ACCT_FRM_DAY__O]
           ,[MONTH_]
           ,[QUARTER]
           ,[YEAR_]
           ,[TIRS_ACCT_ACCT_TO_DAY__OI]
           ,[MONT_1]
           ,[QUART_1]
           ,[YEA_1]
           ,[TIRS_ACCT_CRTD_DAY__OID]
           ,[TIRS_ACCT_DUE_DAY__OID]
           ,[TIRS_ACCT_LAST_MOD_DAY__O]
           ,[TIRS_ACCT_PMNT_DAY__OID]
           ,[TIRS_ACCT_RCV_DAY__OID]
           ,[TIRS_ACCT_RGTN_DAY__OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TIRS_SETT_TIRS_ORIG_CURR_]
           ,[TRANSACTION_REFERENCE]
           ,[TRANSACTION_DATE]
           ,[DOCUMENT_NUMBER]
           ,[INVOICE_NUMBER]
           ,[BYLINE_KEY]
           ,[ANUT_RESRV]
           ,[ANUT_RESRV_USD]
           ,[BEGIN_IBNR]
           ,[BEGIN_IBNR_USD]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND]
           ,[CASH_LOSS_REFUND_USD]
           ,[COM_ACCT_LOSS_REFUND]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[COM_TOT]
           ,[COM_TOT_USD]
           ,[DAC_ASST]
           ,[DAC_ASST_USD]
           ,[DEFRD_COMM]
           ,[DEFRD_COMM_USD]
           ,[DEFRD_RLSD]
           ,[DEFRD_RLSD_USD]
           ,[DEFRD_WTHLD]
           ,[DEFRD_WTHLD_USD]
           ,[EARNED_PREM]
           ,[EARNED_PREM_USD]
           ,[END_IBNR]
           ,[END_IBNR_USD]
           ,[EXCH_DIFF]
           ,[EXCH_DIFF_USD]
           ,[FND_HELD_LOSS]
           ,[FND_HELD_LOSS_USD]
           ,[FND_HELD_PREM]
           ,[FND_HELD_PREM_USD]
           ,[FND_RLSD_LOSS]
           ,[FND_RLSD_LOSS_USD]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_PREM_USD]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET]
           ,[INTR_FND_NET_USD]
           ,[LOB_TOT]
           ,[LOB_TOT_USD]
           ,[LOSS_EXP_PAID]
           ,[LOSS_EXP_PAID_USD]
           ,[LOSS_PAID]
           ,[LOSS_PAID_USD]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT]
           ,[LOSS_PORT_OUT_USD]
           ,[MATH_RESRV]
           ,[MATH_RESRV_USD]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[NO_CLM_RBT]
           ,[NO_CLM_RBT_USD]
           ,[OS_LOSS]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP]
           ,[OS_LOSS_EXP_USD]
           ,[OTHR_EXPNS]
           ,[OTHR_EXPNS_USD]
           ,[OVR_COMM]
           ,[OVR_COMM_USD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT]
           ,[PREM_PORT_OUT_USD]
           ,[PREM_TAX]
           ,[PREM_TAX_USD]
           ,[PROFIT_COMM_PAID]
           ,[PROFIT_COMM_PAID_USD]
           ,[PROV_COMM]
           ,[PROV_COMM_USD]
           ,[RPRT_IBNR]
           ,[RPRT_IBNR_USD]
           ,[STLMT_BAL]
           ,[STLMT_BAL_USD]
           ,[SLDNG_SCL_COMM]
           ,[SLDNG_SCL_COMM_USD]
           ,[TAX_NON_REFUND]
           ,[TAX_NON_REFUND_USD]
           ,[TAX_REFUND]
           ,[TAX_REFUND_USD]
           ,[TIRS_ACCT_BRKRG]
           ,[TIRS_ACCT_BRKRG_USD]
           ,[COMM]
           ,[COMM_USD]
           ,[TIRS_LAE]
           ,[TIRS_LAE_USD]
           ,[ULTMT_PREM]
           ,[ULTMT_PREM_USD]
           ,[UNERND_PREM]
           ,[UNERND_PREM_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[WRTN_PREM]
           ,[WRTN_PREM_USD]
           ,[ZRCH_CONTG_FND]
           ,[ZRCH_CONTG_FND_USD]
           ,[ZRCH_IBNR]
           ,[ZRCH_IBNR_USD]
           ,[SIGN_LN_PCT]
           ,[ACTL_SGN_LN_PCT]
           ,[ACTL_SGN_ORDER_PCT]
           ,[NET_WRTN_PREM]
           ,[NET_WRTN_PREM_USD]
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           ,[REV_CD]
           ,[LOB_NAME]
           ,[PremiumFlag]
           ,[ProRataFlag]
           ,[MainChildFlag]
           ,[BYLINE_KEY_ORIGINAL]
           ,[BLENDED_EXCH_RATE]
           ,[RISK_LOC_CNTRY]
           ,[EARNED_PREM_BLENDED_USD]
           ,[UNERND_PREM_BLENDED_USD]
           ,[WRTN_PREM_BLENDED_USD]
           ,[OTHR_EXPNS_BLENDED_USD]
           ,[TAX_NON_REFUND_BLENDED_USD]
           ,[TIRS_ACCT_BRKRG_BLENDED_USD]
           ,[COMM_BLENDED_USD]
           ,[DAC_ASST_BLENDED_USD]
           ,[UEPR_ORIG_VIEW]
           ,[DAC_ASST_ORIG_VIEW]
           ,[ACCT_PERIOD]
           ,[ACCT_RGTN_DAY]
           ,[ACCT_RGTN_DAY_NEW]
           ,[solvency_II_regulatory_key]
           ,[ADJUSTED_TIRS_ACCT_RGTN_DAY__OID]
           ,[source_key]
           ,[audit_number])
SELECT [CONTRACT_OID]
           ,[CRTD_TIRS_ACCT_USR_OID]
           ,[LST_MOD_TIRS_ACCT_USR_OID]
           ,[PERM_TIRS_ACCT_USR_OID]
           ,[TIRS_ACCT_DOC_TYP_OID]
           ,[TIRS_ACCT_ACCT_FRM_DAY__O]
           ,[MONTH_]
           ,[QUARTER]
           ,[YEAR_]
           ,[TIRS_ACCT_ACCT_TO_DAY__OI]
           ,[MONT_1]
           ,[QUART_1]
           ,[YEA_1]
           ,[TIRS_ACCT_CRTD_DAY__OID]
           ,[TIRS_ACCT_DUE_DAY__OID]
           ,[TIRS_ACCT_LAST_MOD_DAY__O]
           ,[TIRS_ACCT_PMNT_DAY__OID]
           ,[TIRS_ACCT_RCV_DAY__OID]
           ,[TIRS_ACCT_RGTN_DAY__OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TIRS_SETT_TIRS_ORIG_CURR_]
           ,[TRANSACTION_REFERENCE]
           ,[TRANSACTION_DATE]
           ,[DOCUMENT_NUMBER]
           ,[INVOICE_NUMBER]
           ,[BYLINE_KEY]
           ,[ANUT_RESRV]
           ,[ANUT_RESRV_USD]
           ,[BEGIN_IBNR]
           ,[BEGIN_IBNR_USD]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND]
           ,[CASH_LOSS_REFUND_USD]
           ,[COM_ACCT_LOSS_REFUND]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[COM_TOT]
           ,[COM_TOT_USD]
           ,[DAC_ASST]
           ,[DAC_ASST_USD]
           ,[DEFRD_COMM]
           ,[DEFRD_COMM_USD]
           ,[DEFRD_RLSD]
           ,[DEFRD_RLSD_USD]
           ,[DEFRD_WTHLD]
           ,[DEFRD_WTHLD_USD]
           ,[EARNED_PREM]
           ,[EARNED_PREM_USD]
           ,[END_IBNR]
           ,[END_IBNR_USD]
           ,[EXCH_DIFF]
           ,[EXCH_DIFF_USD]
           ,[FND_HELD_LOSS]
           ,[FND_HELD_LOSS_USD]
           ,[FND_HELD_PREM]
           ,[FND_HELD_PREM_USD]
           ,[FND_RLSD_LOSS]
           ,[FND_RLSD_LOSS_USD]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_PREM_USD]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET]
           ,[INTR_FND_NET_USD]
           ,[LOB_TOT]
           ,[LOB_TOT_USD]
           ,[LOSS_EXP_PAID]
           ,[LOSS_EXP_PAID_USD]
           ,[LOSS_PAID]
           ,[LOSS_PAID_USD]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT]
           ,[LOSS_PORT_OUT_USD]
           ,[MATH_RESRV]
           ,[MATH_RESRV_USD]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[NO_CLM_RBT]
           ,[NO_CLM_RBT_USD]
           ,[OS_LOSS]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP]
           ,[OS_LOSS_EXP_USD]
           ,[OTHR_EXPNS]
           ,[OTHR_EXPNS_USD]
           ,[OVR_COMM]
           ,[OVR_COMM_USD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT]
           ,[PREM_PORT_OUT_USD]
           ,[PREM_TAX]
           ,[PREM_TAX_USD]
           ,[PROFIT_COMM_PAID]
           ,[PROFIT_COMM_PAID_USD]
           ,[PROV_COMM]
           ,[PROV_COMM_USD]
           ,[RPRT_IBNR]
           ,[RPRT_IBNR_USD]
           ,[STLMT_BAL]
           ,[STLMT_BAL_USD]
           ,[SLDNG_SCL_COMM]
           ,[SLDNG_SCL_COMM_USD]
           ,[TAX_NON_REFUND]
           ,[TAX_NON_REFUND_USD]
           ,[TAX_REFUND]
           ,[TAX_REFUND_USD]
           ,[TIRS_ACCT_BRKRG]
           ,[TIRS_ACCT_BRKRG_USD]
           ,[COMM]
           ,[COMM_USD]
           ,[TIRS_LAE]
           ,[TIRS_LAE_USD]
           ,[ULTMT_PREM]
           ,[ULTMT_PREM_USD]
           ,[UNERND_PREM]
           ,[UNERND_PREM_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[WRTN_PREM]
           ,[WRTN_PREM_USD]
           ,[ZRCH_CONTG_FND]
           ,[ZRCH_CONTG_FND_USD]
           ,[ZRCH_IBNR]
           ,[ZRCH_IBNR_USD]
           ,[SIGN_LN_PCT]
           ,[ACTL_SGN_LN_PCT]
           ,[ACTL_SGN_ORDER_PCT]
           ,[NET_WRTN_PREM]
           ,[NET_WRTN_PREM_USD]
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           ,[REV_CD]
           ,[LOB_NAME]
           ,[PremiumFlag]
           ,[ProRataFlag]
           ,[MainChildFlag]
           ,[BYLINE_KEY_ORIGINAL]
           ,[BLENDED_EXCH_RATE]
           ,[RISK_LOC_CNTRY]
           ,[EARNED_PREM_BLENDED_USD]
           ,[UNERND_PREM_BLENDED_USD]
           ,[WRTN_PREM_BLENDED_USD]
           ,[OTHR_EXPNS_BLENDED_USD]
           ,[TAX_NON_REFUND_BLENDED_USD]
           ,[TIRS_ACCT_BRKRG_BLENDED_USD]
           ,[COMM_BLENDED_USD]
           ,[DAC_ASST_BLENDED_USD]
           ,[UEPR_ORIG_VIEW]
           ,[DAC_ASST_ORIG_VIEW]
           ,[ACCT_PERIOD]
           ,[ACCT_RGTN_DAY]
           ,[ACCT_RGTN_DAY_NEW]
           ,NULL AS [solvency_II_regulatory_key]
           ,[ADJUSTED_TIRS_ACCT_RGTN_DAY__OID]
           ,[source_key]
           ,[audit_number]
            FROM      EDW_PREPROD.edw2.tds_ri_acct AS K0 
                      --LEFT JOIN EDW_PREPROD..MAP_TIME mtap ON K0.TIRS_CLM_RPRT_DT_DAY__OID = mtap.BE_ID
            WHERE     1 = 1
						AND K0.source_key = @p_source_key
						--AND mtap.K1PERIOD_OF_TIME >= (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
						AND K0.audit_number IN
                (
                    SELECT audit_number FROM #missing_rs_audit_numbers
                )

        SET @vn_rows_processed = ROWCOUNT_BIG();  

		--INVOICE_NUMBER and UNPD_AMT values can change over time... We need to maintain them accurately
		--first update the INVOICE_NUMBER 
		/*
		SELECT      tds.[DOC_NBR]
				   ,tds.[INV_NBR]
				   ,tds.[BYLINE_KEY]
				   ,tds.[CNTRCT_NBR]
				   ,tds.[CNTRCT_NBR_ASSUMED]
				   ,tds.[CNTRCT_NBR_CEDED]
				   ,tds.[ORG_CURR_CD]
		, rsria.DOCUMENT_NUMBER, rsria.INVOICE_NUMBER, rsria.BYLINE_KEY, rsria.TRANSACTION_DATE, rsria.audit_number
		*/
		UPDATE rsria
		SET rsria.INVOICE_NUMBER = tds.INV_NBR
		FROM SRC_TIRS_DB.SSIS.vw_TIRS_ACCT_TDS tds
		JOIN EDW_PREPROD.whsusr.rs_ri_acct rsria
		ON rsria.DOCUMENT_NUMBER = tds.[DOC_NBR]
		AND rsria.BYLINE_KEY = tds.[BYLINE_KEY]
		WHERE rsria.source_key = 4
		AND rsria.INVOICE_NUMBER != tds.INV_NBR COLLATE DATABASE_DEFAULT

		--next update the UNPD_AMT values
		--put the source values in a temporary table
		SELECT      tds.[DOC_NBR]
				   ,tds.[INV_NBR]
				   ,tds.[BYLINE_KEY]
				   ,tds.[CNTRCT_NBR]
				   ,tds.[CNTRCT_NBR_ASSUMED]
				   ,tds.[CNTRCT_NBR_CEDED]
				   ,tds.[ORG_CURR_CD]
				   ,SUM(tds.UNPD_AMT_ORIG) AS UNPD_AMT_ORIG_TDS
				   ,SUM(tds.UNPD_AMT_USD) AS UNPD_AMT_USD_TDS
		INTO #tds
		FROM SRC_TIRS_DB.SSIS.vw_TIRS_ACCT_TDS tds
		JOIN EDW_PREPROD.whsusr.rs_ri_acct rsria
		ON rsria.DOCUMENT_NUMBER = tds.[DOC_NBR]
		AND rsria.BYLINE_KEY = tds.[BYLINE_KEY]
		WHERE rsria.source_key = 4
		GROUP BY    tds.[DOC_NBR]
				   ,tds.[INV_NBR]
				   ,tds.[BYLINE_KEY]
				   ,tds.[CNTRCT_NBR]
				   ,tds.[CNTRCT_NBR_ASSUMED]
				   ,tds.[CNTRCT_NBR_CEDED]
				   ,tds.[ORG_CURR_CD]

		/*
		SELECT      tds.[DOC_NBR]
				   ,tds.[INV_NBR]
				   ,tds.[BYLINE_KEY]
				   ,tds.[CNTRCT_NBR]
				   ,tds.[CNTRCT_NBR_ASSUMED]
				   ,tds.[CNTRCT_NBR_CEDED]
				   ,tds.[ORG_CURR_CD]
				   ,tds.UNPD_AMT_ORIG_TDS
				   ,tds.UNPD_AMT_USD_TDS
		, rsria.DOCUMENT_NUMBER, rsria.INVOICE_NUMBER, rsria.BYLINE_KEY, rsria.TRANSACTION_DATE, rsria.audit_number, rsria.UNPD_AMT_ORIG, rsria.UNPD_AMT_USD
		*/
		UPDATE rsria
		SET rsria.UNPD_AMT_ORIG = tds.UNPD_AMT_ORIG_TDS
		, rsria.UNPD_AMT_USD = tds.UNPD_AMT_USD_TDS
		FROM #tds tds
		JOIN EDW_PREPROD.whsusr.rs_ri_acct rsria
		ON rsria.DOCUMENT_NUMBER = tds.[DOC_NBR]
		AND rsria.BYLINE_KEY = tds.[BYLINE_KEY]
		WHERE rsria.source_key = 4
		AND (tds.UNPD_AMT_ORIG_TDS != rsria.UNPD_AMT_ORIG-- COLLATE DATABASE_DEFAULT
		 OR tds.UNPD_AMT_USD_TDS != rsria.UNPD_AMT_USD)


-- Temporary Fix for TIRS Ceded Transactions on Assumed Contracts

        --DROP TABLE #AssumedContracts

        SELECT  DISTINCT
                CONVERT(VARCHAR(10), ISNULL(ad.doc_key, ad.doc_no)) COLLATE Latin1_General_CI_AI DocNumber
        INTO    #AssumedContracts
        FROM    SRC_TIRS_DB.dbo.acct_doc ad
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ad.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_doc_type dt ON dt.doc_type_cd = ad.doc_type_cd
                INNER JOIN SRC_TIRS_DB.dbo.acct_byline ab ON ab.doc_key = ad.doc_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
        WHERE   ad.assumed_ceded_flg = 'C';  -- ceded transactions

		--SELECT TOp 10 * FROM #AssumedContracts WHERE DocNumber IN (1454979, 1454978)

        UPDATE  rs
        SET     ANUT_RESRV = 0 ,
                ANUT_RESRV_USD = 0 ,
                BEGIN_IBNR = 0 ,
                BEGIN_IBNR_USD = 0 ,
                CASH_LOSS_ADV_AMT = 0 ,
                CASH_LOSS_ADV_AMT_USD = 0 ,
                CASH_LOSS_REFUND = 0 ,
                CASH_LOSS_REFUND_USD = 0 ,
                COM_ACCT_LOSS_REFUND = 0 ,
                COM_ACCT_LOSS_REFUND_USD = 0 ,
                COM_TOT = 0 ,
                COM_TOT_USD = 0 ,
                DAC_ASST = 0 ,
                DAC_ASST_USD = 0 ,
                DEFRD_COMM = 0 ,
                DEFRD_COMM_USD = 0 ,
                DEFRD_RLSD = 0 ,
                DEFRD_RLSD_USD = 0 ,
                DEFRD_WTHLD = 0 ,
                DEFRD_WTHLD_USD = 0 ,
                EARNED_PREM = 0 ,
                EARNED_PREM_USD = 0 ,
                END_IBNR = 0 ,
                END_IBNR_USD = 0 ,
                EXCH_DIFF = 0 ,
                EXCH_DIFF_USD = 0 ,
                FND_HELD_LOSS = 0 ,
                FND_HELD_LOSS_USD = 0 ,
                FND_HELD_PREM = 0 ,
                FND_HELD_PREM_USD = 0 ,
                FND_RLSD_LOSS = 0 ,
                FND_RLSD_LOSS_USD = 0 ,
                FND_RLSD_PREM = 0 ,
                FND_RLSD_PREM_USD = 0 ,
                INTR_FND_GRSS = 0 ,
                INTR_FND_GRSS_USD = 0 ,
                INTR_FND_NET = 0 ,
                INTR_FND_NET_USD = 0 ,
                LOB_TOT = 0 ,
                LOB_TOT_USD = 0 ,
                LOSS_EXP_PAID = 0 ,
                LOSS_EXP_PAID_USD = 0 ,
                LOSS_PAID = 0 ,
                LOSS_PAID_USD = 0 ,
                LOSS_PORT_IN = 0 ,
                LOSS_PORT_IN_USD = 0 ,
                LOSS_PORT_OUT = 0 ,
                LOSS_PORT_OUT_USD = 0 ,
                MATH_RESRV = 0 ,
                MATH_RESRV_USD = 0 ,
                NET_BAL_AMT_ORIG = 0 ,
                NET_BAL_AMT_USD = 0 ,
                NO_CLM_RBT = 0 ,
                NO_CLM_RBT_USD = 0 ,
                OS_LOSS = 0 ,
                OS_LOSS_USD = 0 ,
                OS_LOSS_EXP = 0 ,
                OS_LOSS_EXP_USD = 0 ,
                OTHR_EXPNS = 0 ,
                OTHR_EXPNS_USD = 0 ,
                OVR_COMM = 0 ,
                OVR_COMM_USD = 0 ,
                PREM_PORT_IN = 0 ,
                PREM_PORT_IN_USD = 0 ,
                PREM_PORT_OUT = 0 ,
                PREM_PORT_OUT_USD = 0 ,
                PREM_TAX = 0 ,
                PREM_TAX_USD = 0 ,
                PROFIT_COMM_PAID = 0 ,
                PROFIT_COMM_PAID_USD = 0 ,
                PROV_COMM = 0 ,
                PROV_COMM_USD = 0 ,
                RPRT_IBNR = 0 ,
                RPRT_IBNR_USD = 0 ,
                STLMT_BAL = 0 ,
                STLMT_BAL_USD = 0 ,
                SLDNG_SCL_COMM = 0 ,
                SLDNG_SCL_COMM_USD = 0 ,
                TAX_NON_REFUND = 0 ,
                TAX_NON_REFUND_USD = 0 ,
                TAX_REFUND = 0 ,
                TAX_REFUND_USD = 0 ,
                TIRS_ACCT_BRKRG = 0 ,
                TIRS_ACCT_BRKRG_USD = 0 ,
                COMM = 0 ,
                COMM_USD = 0 ,
                TIRS_LAE = 0 ,
                TIRS_LAE_USD = 0 ,
                ULTMT_PREM = 0 ,
                ULTMT_PREM_USD = 0 ,
                UNERND_PREM = 0 ,
                UNERND_PREM_USD = 0 ,
                UNPD_AMT_ORIG = 0 ,
                UNPD_AMT_USD = 0 ,
                WRTN_PREM = 0 ,
                WRTN_PREM_USD = 0 ,
                ZRCH_CONTG_FND = 0 ,
                ZRCH_CONTG_FND_USD = 0 ,
                ZRCH_IBNR = 0 ,
                ZRCH_IBNR_USD = 0
        FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
                INNER JOIN #AssumedContracts tt ON tt.DocNumber = rs.DOCUMENT_NUMBER
		WHERE rs.source_key =@p_source_key

			-- tirs issue - moved from src_drw_db.SSIS.usp_DRW_Post_Build_RS_DIRECT_ACCOUNT (which is no longer called anywhere) to here as part of ECU-24

			UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
			SET     CONTRACT_OID = '116254010'
			WHERE   CONTRACT_OID IN ( '115658667' )


 /*Collect values for the etl_contoller:*/  
        --SET @vn_rows_processed = ROWCOUNT_BIG();  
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
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id,
            @ps_parameter = @p_source_key;
  
        COMMIT TRANSACTION;

    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id,
            @ps_parameter = @p_source_key;
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;

