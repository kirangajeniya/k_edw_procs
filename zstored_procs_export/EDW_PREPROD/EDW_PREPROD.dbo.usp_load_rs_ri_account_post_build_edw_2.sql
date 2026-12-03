-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_ri_account_post_build_edw_2


--exec EDW_PREPROD.dbo.usp_load_rs_ri_account_post_build_edw_2 4

CREATE PROCEDURE dbo.usp_load_rs_ri_account_post_build_edw_2
  (
    @p_source_key TINYINT
  )
AS
	/*****************************************************************************
	**		Name:	usp_load_rs_ri_account_post_build_edw_2
	**		Desc:	Applies allocation updates to RSRIA
	**	 			
	**
	**		Date:		Author:			       Description:
	**		----------	------------	       ---------------------------------------
	**		2023-11-16	Robert Mc Gonigle	   Initial version
			2024-09-18	Kanagavel A				Source key filter is added in RS_RI_ACCT update to avoid changing OB transactions 
	******************************************************************************/

    SET NOCOUNT ON;
    -- SET ANSI_WARNINGS OFF    

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;


		if isnull(@p_source_key,1) = 1
        BEGIN
            GOTO ENDPROC
        END



		IF (@p_source_key = 4)  -- TIRS
		BEGIN

-- Temporary Fix for TIRS Ceded Transactions on Assumed Contracts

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

		--SELECT TOP 10 * FROM #AssumedContracts WHERE DocNumber = '1473381'  -- present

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
                   ,tds.LAST_MOD_USR_ID
				   ,tds.LAST_MOD_DT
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
				   ,tds.LAST_MOD_USR_ID
				   ,tds.LAST_MOD_DT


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
		AND rsria.DOCUMENT_NUMBER NOT IN (SELECT DocNumber FROM #AssumedContracts)

		-- UPDATE LST_MOD_TIRS_ACCT_USR_OID and TIRS_ACCT_LAST_MOD_DAY__O - these also change over time
		UPDATE rsria
		SET rsria.LST_MOD_TIRS_ACCT_USR_OID = ltau.OLD_BE_ID
		--SELECT rsria.DOCUMENT_NUMBER, rsria.LST_MOD_TIRS_ACCT_USR_OID, ltau.OLD_BE_ID
		FROM #tds tds
		JOIN EDW_PREPROD.whsusr.rs_ri_acct rsria
		ON rsria.DOCUMENT_NUMBER = tds.[DOC_NBR]
		AND rsria.BYLINE_KEY = tds.[BYLINE_KEY]
		JOIN EDW_PREPROD.cognos.att_tirs_acct_usr ltau
		ON tds.LAST_MOD_USR_ID = ltau.TIRS_ACCT_USR_CD
		AND ltau.END_DATE = '9999-12-31 00:00:00.000'
		AND ltau.BE_NAME NOT IN ('Uncoded', 'Not classified at this level')
		WHERE rsria.source_key = 4
		AND (ltau.OLD_BE_ID != rsria.LST_MOD_TIRS_ACCT_USR_OID)-- COLLATE DATABASE_DEFAULT
		--ORDER BY 1

		--SELECT LST_MOD_TIRS_ACCT_USR_OID, COUNT(*) FROM EDW_PREPROD.whsusr.rs_ri_acct GROUP BY LST_MOD_TIRS_ACCT_USR_OID ORDER BY LST_MOD_TIRS_ACCT_USR_OID
		--SELECT LAST_MOD_USR_ID, COUNT(*) FROM #tds GROUP BY LAST_MOD_USR_ID ORDER BY LAST_MOD_USR_ID
		--SELECT * FROM EDW_PREPROD.cognos.att_tirs_acct_usr ltau
		
		UPDATE rsria
		SET rsria.TIRS_ACCT_LAST_MOD_DAY__O = LAST_MOD_DT.BE_ID
		--SELECT rsria.DOCUMENT_NUMBER, rsria.TIRS_ACCT_LAST_MOD_DAY__O, LAST_MOD_DT.BE_ID
		FROM #tds tds
		JOIN EDW_PREPROD.whsusr.rs_ri_acct rsria
		ON rsria.DOCUMENT_NUMBER = tds.[DOC_NBR]
		AND rsria.BYLINE_KEY = tds.[BYLINE_KEY]
		JOIN EDW_PREPROD.dbo.map_time LAST_MOD_DT
		ON tds.LAST_MOD_DT COLLATE DATABASE_DEFAULT = LAST_MOD_DT.DAY_CODE 
		WHERE rsria.source_key = 4
		AND (LAST_MOD_DT.BE_ID != rsria.TIRS_ACCT_LAST_MOD_DAY__O)-- COLLATE DATABASE_DEFAULT
		--ORDER BY 1

          END -- TIRS
ENDPROC:

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading RS_DIRECT_CLAIM_IN between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

