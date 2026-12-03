-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_tirs_clm


CREATE PROCEDURE [dbo].[usp_load_map_tirs_clm]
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

        --create a tempory table containing all the ids we need to update
        --SELECT be_id FROM edw_preprod.cognos.map_tirs_clm WHERE load_into_mtc = 1 AND be_id IS NOT NULL

        DELETE mtc
        FROM edw_preprod.dbo.map_tirs_clm mtc
        JOIN edw_preprod.cognos.map_tirs_clm cmtc
        ON mtc.BE_ID = cmtc.BE_ID
        AND cmtc.load_into_mtc = 1

        --SELECT TOP 10 * FROM EDW_PREPROD.dbo.map_tirs_clm

        INSERT  INTO EDW_PREPROD.dbo.map_tirs_clm
                ( be_id ,
                  start_date ,
                  end_date ,
	                TIRS_LOB,
	                TIRS_LOB_NAME,
	                TIRS_LOB_CD,
	                ASSM_CEDED,
	                ASSM_CEDED_NAME,
	                ASSM_CEDED_FLG_CD,
	                CLM_CAT,
	                CLM_CAT_NAME,
	                CLM_CAT_CD,
	                CNTY,
	                CNTY_NAME,
	                CNTY_CD,
	                TIRS_CLM,
	                TIRS_CLM_NAME,
	                TIRS_CLM_CD,
	                DSP_TOT_AMT,
	                CEDNG_REF_NBR,
	                PLCY_LMT,
	                CRSS_REF_CLM_NBR,
	                CDNT_SHR_STLMT,
	                GRSS_STLMT_AMT,
	                BRKR_REF_NBR,
	                DSP_RES_AMT,
	                CITY,
	                OLD_CLM_NBR,
	                TRTY,
	                CLMT,
	                ZIP,
	                PTNL_REC_AMT,
	                TRIAL_YR,
	                REINSTMT_AMT,
	                INSRD,
	                PLNTF_AGE,
	                PAYEE,
	                LOC,
	                PARENT_CLM_NBR,
	                CLAIM_MASTER_ENTRY_DATE,
	                CLAIM_CREATE_ID,
	                LOSS_DESC_TEXT,
	                DIARY_FREQUENCY,
	                DIARY_EMPLOYEE_NAME,
	                DIARY_DUE_DATE_DT,
	                CLM_TXN,
	                CLM_TXN_NAME,
	                CLM_TXN_CD,
	                OFFST_TRANS_NBR,
	                SUN_EXPRT_FLG,
	                US_EXCH_RATE,
	                CRTD_ID,
	                CEDED_TRTY,
	                RECON_KEY,
	                LMT_EXCH_RATE,
	                TCH_ID,
	                SYS_SRC_TXT,
	                STT,
	                STT_NAME,
	                STT_CD,
	                CTRY,
	                CTRY_NAME,
	                CTRY_CODE,
	                RPRT_OFF,
	                RPRT_OFF_NAME,
	                RPRT_OFF_CD,
	                LIAB_ASSMNT,
	                LIAB_ASSMNT_NAME,
	                LIAB_ASSMNT_CD,
	                CLM_PLCY_TYP,
	                CLM_PLCY_TYP_NAME,
	                CLM_PLCY_TYP_CD,
	                TIRS_CLM_TYP,
	                TIRS_CLM_TYP_NAME,
	                TIRS_CLM_TYP_CD,
	                FNL_DSP,
	                FNL_DSP_NAME,
	                FNL_DSP_CD,
	                TIRS_CLM_STATUS,
	                TIRS_CLM_STATUS_CD_NAME,
	                TIRS_CLM_STATUS_CD,
	                CLM_NTR,
	                CLM_NTR_NAME,
	                CLM_NTR_CD,
	                INJR_TYP,
	                INJR_TYP_NAME,
	                INJR_TYP_CD,
	                LAST_MOD,
	                LAST_MOD_NAME,
	                LAST_MOD_CD,
	                RES_RSN,
	                RES_RSN_NAME,
	                RES_RSN_CD,
	                RES_STATUS,
	                RES_STATUS_NAME,
	                RES_STATUS_CD,
	                CLM_RES,
	                CLM_RES_NAME,
	                CLM_RES_CD,
	                RES_TYP,
	                RES_TYP_NAME,
	                RES_TYP_CD,
	                ALAE,
	                ALAE_NAME,
	                ALAE_CD,
	                EXMNR,
	                EXMNR_NAME,
	                EXMNR_CD
--                  ,old_be_id ,
                 ,insert_datetime ,
                  source_key
                )
                SELECT  be_id ,
                  start_date ,
                  end_date ,
	                TIRS_LOB,
	                TIRS_LOB_NAME,
	                TIRS_LOB_CD,
	                ASSM_CEDED,
	                ASSM_CEDED_NAME,
	                ASSM_CEDED_FLG_CD,
	                CLM_CAT,
	                CLM_CAT_NAME,
	                CLM_CAT_CD,
	                CNTY,
	                CNTY_NAME,
	                CNTY_CD,
	                TIRS_CLM,
	                TIRS_CLM_NAME,
	                TIRS_CLM_CD,
	                DSP_TOT_AMT,
	                CEDNG_REF_NBR,
	                PLCY_LMT,
	                CRSS_REF_CLM_NBR,
	                CDNT_SHR_STLMT,
	                GRSS_STLMT_AMT,
	                BRKR_REF_NBR,
	                DSP_RES_AMT,
	                CITY,
	                OLD_CLM_NBR,
	                TRTY,
	                CLMT,
	                ZIP,
	                PTNL_REC_AMT,
	                TRIAL_YR,
	                REINSTMT_AMT,
	                INSRD,
	                PLNTF_AGE,
	                PAYEE,
	                LOC,
	                PARENT_CLM_NBR,
	                CLAIM_MASTER_ENTRY_DATE,
	                CLAIM_CREATE_ID,
	                LOSS_DESC_TEXT,
	                DIARY_FREQUENCY,
	                DIARY_EMPLOYEE_NAME,
	                DIARY_DUE_DATE_DT,
	                CLM_TXN,
	                CLM_TXN_NAME,
	                CLM_TXN_CD,
	                OFFST_TRANS_NBR,
	                SUN_EXPRT_FLG,
	                US_EXCH_RATE,
	                CRTD_ID,
	                CEDED_TRTY,
	                RECON_KEY,
	                LMT_EXCH_RATE,
	                TCH_ID,
	                SYS_SRC_TXT,
	                STT,
	                STT_NAME,
	                STT_CD,
	                CTRY,
	                CTRY_NAME,
	                CTRY_CODE,
	                RPRT_OFF,
	                RPRT_OFF_NAME,
	                RPRT_OFF_CD,
	                LIAB_ASSMNT,
	                LIAB_ASSMNT_NAME,
	                LIAB_ASSMNT_CD,
	                CLM_PLCY_TYP,
	                CLM_PLCY_TYP_NAME,
	                CLM_PLCY_TYP_CD,
	                TIRS_CLM_TYP,
	                TIRS_CLM_TYP_NAME,
	                TIRS_CLM_TYP_CD,
	                FNL_DSP,
	                FNL_DSP_NAME,
	                FNL_DSP_CD,
	                TIRS_CLM_STATUS,
	                TIRS_CLM_STATUS_CD_NAME,
	                TIRS_CLM_STATUS_CD,
	                CLM_NTR,
	                CLM_NTR_NAME,
	                CLM_NTR_CD,
	                INJR_TYP,
	                INJR_TYP_NAME,
	                INJR_TYP_CD,
	                LAST_MOD,
	                LAST_MOD_NAME,
	                LAST_MOD_CD,
	                RES_RSN,
	                RES_RSN_NAME,
	                RES_RSN_CD,
	                RES_STATUS,
	                RES_STATUS_NAME,
	                RES_STATUS_CD,
	                CLM_RES,
	                CLM_RES_NAME,
	                CLM_RES_CD,
	                RES_TYP,
	                RES_TYP_NAME,
	                RES_TYP_CD,
	                ALAE,
	                ALAE_NAME,
	                ALAE_CD,
	                EXMNR,
	                EXMNR_NAME,
	                EXMNR_CD
--                  ,old_be_id ,
                 ,insert_datetime ,
                  source_key
                FROM cognos.map_tirs_clm
                WHERE load_into_mtc = 1;

        ---
        ---  update edw_preprod.cognos.map_tirs_clm to say we loaded the changed records
        ---
        UPDATE edw_preprod.cognos.map_tirs_clm
        SET load_into_mtc = 0
        WHERE load_into_mtc = 1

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

