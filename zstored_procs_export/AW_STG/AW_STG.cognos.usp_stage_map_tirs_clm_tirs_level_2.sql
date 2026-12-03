-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_tirs_clm_tirs_level_2


--EXEC cognos.[usp_stage_map_tirs_clm_tirs_level_2]
--SELECT TOP 1000 * FROM cognos.[map_tirs_clm] WHERE claim_level = 2

CREATE PROCEDURE cognos.[usp_stage_map_tirs_clm_tirs_level_2]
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

        DELETE  FROM cognos.map_tirs_clm
        WHERE   claim_level = 2;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO cognos.[map_tirs_clm]
                ( claim_level ,
                  [be_id] ,
                  [START_DATE] ,
                  [END_DATE] ,
	                [TIRS_LOB] ,
	                [TIRS_LOB_NAME] ,
	                [TIRS_LOB_CD] ,

	                [ASSM_CEDED] ,
	                [ASSM_CEDED_NAME] ,
	                [ASSM_CEDED_FLG_CD] ,
	                [CLM_CAT] ,
	                [CLM_CAT_NAME] ,
	                [CLM_CAT_CD] ,

	                [LOC] ,
	                [CNTY] ,
	                [CNTY_NAME] ,
	                [CNTY_CD] ,
	                [CITY] ,
	                [STT] ,
	                [STT_NAME] ,
	                [STT_CD] ,
	                [ZIP] ,
	                [CTRY] ,
	                [CTRY_NAME] ,
	                [CTRY_CODE] ,

	                [TIRS_CLM] ,
	                [TIRS_CLM_NAME] ,
	                [TIRS_CLM_CD] ,

	                [DSP_TOT_AMT] ,
	                [CEDNG_REF_NBR] ,
	                [PLCY_LMT] ,
	                [CRSS_REF_CLM_NBR] ,
	                [CDNT_SHR_STLMT] ,
	                [GRSS_STLMT_AMT] ,
	                [BRKR_REF_NBR] ,
	                [DSP_RES_AMT] ,
	                [OLD_CLM_NBR] ,
	                [TRTY] ,
	                [CLMT] ,
	                [PTNL_REC_AMT] ,
	                [TRIAL_YR] ,
	                [REINSTMT_AMT] ,
	                [INSRD] ,
	                [PLNTF_AGE] ,
	                [PAYEE] ,
	                [PARENT_CLM_NBR] ,
	                [CLAIM_MASTER_ENTRY_DATE] ,
	                [CLAIM_CREATE_ID] ,
	                [LOSS_DESC_TEXT] ,
	                [DIARY_FREQUENCY] ,
	                [DIARY_EMPLOYEE_NAME] ,
	                [DIARY_DUE_DATE_DT] ,
	                [CLM_TXN] ,
	                [CLM_TXN_NAME] ,
	                [CLM_TXN_CD] ,
	                [OFFST_TRANS_NBR] ,
	                [SUN_EXPRT_FLG] ,
	                [US_EXCH_RATE] ,
	                [CRTD_ID] ,
	                [CEDED_TRTY] ,
	                [RECON_KEY] ,
	                [LMT_EXCH_RATE] ,
	                [TCH_ID] ,
	                [SYS_SRC_TXT] ,

	                [RPRT_OFF] ,
	                [RPRT_OFF_NAME] ,
	                [RPRT_OFF_CD] ,
	                [LIAB_ASSMNT] ,
	                [LIAB_ASSMNT_NAME] ,
	                [LIAB_ASSMNT_CD] ,
	                [CLM_PLCY_TYP] ,
	                [CLM_PLCY_TYP_NAME] ,
	                [CLM_PLCY_TYP_CD] ,
	                [TIRS_CLM_TYP] ,
	                [TIRS_CLM_TYP_NAME] ,
	                [TIRS_CLM_TYP_CD] ,
	                [FNL_DSP] ,
	                [FNL_DSP_NAME] ,
	                [FNL_DSP_CD] ,
	                [TIRS_CLM_STATUS] ,
	                [TIRS_CLM_STATUS_CD_NAME] ,
	                [TIRS_CLM_STATUS_CD] ,
	                [CLM_NTR] ,
	                [CLM_NTR_NAME] ,
	                [CLM_NTR_CD] ,
	                [INJR_TYP] ,
	                [INJR_TYP_NAME] ,
	                [INJR_TYP_CD] ,
	                [LAST_MOD] ,
	                [LAST_MOD_NAME] ,
	                [LAST_MOD_CD] ,
	                [RES_RSN] ,
	                [RES_RSN_NAME] ,
	                [RES_RSN_CD] ,
	                [RES_STATUS] ,
	                [RES_STATUS_NAME] ,
	                [RES_STATUS_CD] ,
	                [CLM_RES] ,
	                [CLM_RES_NAME] ,
	                [CLM_RES_CD] ,
	                [RES_TYP] ,
	                [RES_TYP_NAME] ,
	                [RES_TYP_CD] ,
	                [ALAE] ,
	                [ALAE_NAME] ,
	                [ALAE_CD] ,
	                [EXMNR] ,
	                [EXMNR_NAME] ,
	                [EXMNR_CD]
                  ,source_key
                )
               SELECT  2 AS claim_level ,
                        ct.old_be_id AS be_id ,
						ct.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE ,
	                      mtc.TIRS_LOB ,
	                      mtc.TIRS_LOB_NAME ,
	                      mtc.TIRS_LOB_CD ,

	                      mtc.ASSM_CEDED , 
	                      mtc.ASSM_CEDED_NAME ,
	                      mtc.ASSM_CEDED_FLG_CD ,

	                      mtc.CLM_CAT , --Not Set for OB Entries, points to 'Uncoded' entry in edw_preprod.dbo.ATT_CLM_CAT
	                      mtc.CLM_CAT_NAME ,
	                      mtc.CLM_CAT_CD ,
                        
                        		
	                      mtc.LOC ,
	                      mtc.CNTY ,
	                      mtc.CNTY_NAME ,
	                      mtc.CNTY_CD ,  
                        mtc.CITY ,
	                      mtc.STT ,
	                      mtc.STT_NAME ,
	                      mtc.STT_CD ,  
	                      mtc.ZIP ,
	                      mtc.CTRY ,
	                      mtc.CTRY_NAME ,
	                      mtc.CTRY_CODE ,

	                      mtc.TIRS_CLM ,
	                      mtc.TIRS_CLM_NAME ,
	                      mtc.TIRS_CLM_CD ,

	                      mtc.DSP_TOT_AMT ,
	                      mtc.CEDNG_REF_NBR ,
	                      mtc.PLCY_LMT ,
	                      mtc.CRSS_REF_CLM_NBR ,
	                      mtc.CDNT_SHR_STLMT ,
	                      mtc.GRSS_STLMT_AMT ,
	                      mtc.BRKR_REF_NBR ,
	                      mtc.DSP_RES_AMT ,

	                      mtc.OLD_CLM_NBR ,
	                      mtc.TRTY ,
	                      mtc.CLMT ,

	                      mtc.PTNL_REC_AMT ,
	                      mtc.TRIAL_YR ,
	                      mtc.REINSTMT_AMT ,
	                      mtc.INSRD ,
	                      mtc.PLNTF_AGE ,
	                      mtc.PAYEE ,

	                      mtc.PARENT_CLM_NBR ,
	                      mtc.CLAIM_MASTER_ENTRY_DATE ,
	                      mtc.CLAIM_CREATE_ID ,
	                      mtc.LOSS_DESC_TEXT ,
	                      mtc.DIARY_FREQUENCY ,
	                      mtc.DIARY_EMPLOYEE_NAME ,
	                      mtc.DIARY_DUE_DATE_DT ,

	                      ct.old_be_id AS CLM_TXN , 
	                      ct.be_name AS CLM_TXN_NAME ,
	                      c.CLM_TXN_CD ,

	                      c.OFFST_TRANS_NBR ,
	                      c.SUN_EXPRT_FLG ,
	                      c.US_EXCH_RATE ,
	                      c.CRTD_ID ,
	                      c.CEDED_TRTY ,
	                      c.RECON_KEY ,
	                      c.LMT_EXCH_RATE ,
	                      c.TOUCH_ID AS TCH_ID ,
	                      c.SYS_SRC_TXT ,
	                      mtc.RPRT_OFF ,
	                      mtc.RPRT_OFF_NAME ,
	                      mtc.RPRT_OFF_CD ,  

	                      mtc.LIAB_ASSMNT ,
	                      mtc.LIAB_ASSMNT_NAME ,
	                      mtc.LIAB_ASSMNT_CD ,  
	                      mtc.CLM_PLCY_TYP ,
	                      mtc.CLM_PLCY_TYP_NAME ,
	                      mtc.CLM_PLCY_TYP_CD ,

	                      mtc.TIRS_CLM_TYP ,
	                      mtc.TIRS_CLM_TYP_NAME ,
	                      mtc.TIRS_CLM_TYP_CD ,

	                      mtc.FNL_DSP ,
	                      mtc.FNL_DSP_NAME ,
	                      mtc.FNL_DSP_CD , 

	                      mtc.TIRS_CLM_STATUS ,
                        mtc.TIRS_CLM_STATUS_CD_NAME ,
                        mtc.TIRS_CLM_STATUS_CD ,

	                      mtc.CLM_NTR ,
	                      mtc.CLM_NTR_NAME ,
	                      mtc.CLM_NTR_CD ,

	                      mtc.INJR_TYP ,
                        mtc.INJR_TYP_NAME ,
	                      mtc.INJR_TYP_CD ,

	                      mtc.LAST_MOD ,
	                      mtc.LAST_MOD_NAME ,
	                      mtc.LAST_MOD_CD ,  


	                      mtc.RES_RSN ,
	                      mtc.RES_RSN_NAME ,
	                      mtc.RES_RSN_CD ,  -- not in use
	                      mtc.RES_STATUS ,
	                      mtc.RES_STATUS_NAME ,
	                      mtc.RES_STATUS_CD ,  -- not in use
	                      mtc.CLM_RES ,
	                      mtc.CLM_RES_NAME ,
	                      mtc.CLM_RES_CD ,  -- not in use
	                      mtc.RES_TYP ,
	                      mtc.RES_TYP_NAME ,
	                      mtc.RES_TYP_CD ,  -- not in use
	                      mtc.ALAE ,
	                      mtc.ALAE_NAME ,
	                      mtc.ALAE_CD ,   
	                      mtc.EXMNR ,
	                      mtc.EXMNR_NAME ,
	                      mtc.EXMNR_CD
                        , CAST(4 AS TINYINT) AS source_key -- TIRS/Phoenix

				FROM    edw_staging.tirs.claimTransactions c
                JOIN AW_STG.cognos.map_tirs_clm mtc ON mtc.TIRS_CLM_CD = c.TIRS_CLM_CD 
                                                      AND mtc.claim_level = 1
                LEFT JOIN EDW_PREPROD.cognos.att_clm_txn ct ON ct.CLM_TXN_CD = c.CLM_TXN_CD
                                                      AND ct.end_date > @run_date
                                                      AND ct.start_date <= @run_date		 

				 --LEFT JOIN EDW_PREPROD.cognos.ATT_EXMNR ex
     --            ON c.TOUCH_ID = ex.EXMNR_CD
     --             AND ex.end_date > @run_date
     --             AND ex.start_date <= @run_date

---------------------------
---  Set hash_value
---------------------------
            UPDATE  AW_STG.cognos.map_tirs_clm
            SET     hash_value = HASHBYTES('SHA1',
                  + ISNULL(RTRIM(TIRS_LOB), '')
                  + ISNULL(RTRIM(ASSM_CEDED), '')
                  + ISNULL(RTRIM(CLM_CAT), '')
                  + ISNULL(RTRIM(CNTY), '')
                  + ISNULL(RTRIM(TIRS_CLM), '')
                  + ISNULL(RTRIM(DSP_TOT_AMT), '')
                  + ISNULL(RTRIM(CEDNG_REF_NBR), '')
                  + ISNULL(RTRIM(PLCY_LMT), '')
                  + ISNULL(RTRIM(CRSS_REF_CLM_NBR), '')
                  + ISNULL(RTRIM(CDNT_SHR_STLMT), '')
                  + ISNULL(RTRIM(GRSS_STLMT_AMT), '')
                  + ISNULL(RTRIM(BRKR_REF_NBR), '')
                  + ISNULL(RTRIM(DSP_RES_AMT), '')
                  + ISNULL(RTRIM(CITY), '')
                  + ISNULL(RTRIM(OLD_CLM_NBR), '')
                  + ISNULL(RTRIM(TRTY), '')
                  + ISNULL(RTRIM(CLMT), '')
                  + ISNULL(RTRIM(ZIP), '')
                  + ISNULL(RTRIM(PTNL_REC_AMT), '')
                  + ISNULL(RTRIM(TRIAL_YR), '')
                  + ISNULL(RTRIM(REINSTMT_AMT), '')
                  + ISNULL(RTRIM(INSRD), '')
                  + ISNULL(RTRIM(PLNTF_AGE), '')
                  + ISNULL(RTRIM(PAYEE), '')
                  + ISNULL(RTRIM(LOC), '')
                  + ISNULL(RTRIM(PARENT_CLM_NBR), '')
                  + ISNULL(RTRIM(CLAIM_MASTER_ENTRY_DATE), '')
                  + ISNULL(RTRIM(CLAIM_CREATE_ID), '')
                  + ISNULL(RTRIM(LOSS_DESC_TEXT), '')
                  + ISNULL(RTRIM(DIARY_FREQUENCY), '')
                  + ISNULL(RTRIM(DIARY_EMPLOYEE_NAME), '')
                  + ISNULL(RTRIM(DIARY_DUE_DATE_DT), '')
                  + ISNULL(RTRIM(CLM_TXN), '')
                  + ISNULL(RTRIM(OFFST_TRANS_NBR), '')
                  + ISNULL(RTRIM(SUN_EXPRT_FLG), '')
                  + ISNULL(RTRIM(US_EXCH_RATE), '')
                  + ISNULL(RTRIM(CRTD_ID), '')
                  + ISNULL(RTRIM(CEDED_TRTY), '')
                  + ISNULL(RTRIM(RECON_KEY), '')
                  + ISNULL(RTRIM(LMT_EXCH_RATE), '')
                  + ISNULL(RTRIM(TCH_ID), '')
                  + ISNULL(RTRIM(SYS_SRC_TXT), '')
                  + ISNULL(RTRIM(STT), '')
                  + ISNULL(RTRIM(STT_NAME), '')
                  + ISNULL(RTRIM(STT_CD), '')
                  + ISNULL(RTRIM(CTRY), '')
                  + ISNULL(RTRIM(CTRY_NAME), '')
                  + ISNULL(RTRIM(CTRY_CODE), '')
                  + ISNULL(RTRIM(RPRT_OFF), '')
                  + ISNULL(RTRIM(LIAB_ASSMNT), '')
                  + ISNULL(RTRIM(CLM_PLCY_TYP), '')
                  + ISNULL(RTRIM(TIRS_CLM_TYP), '')
                  + ISNULL(RTRIM(FNL_DSP), '')
                  + ISNULL(RTRIM(TIRS_CLM_STATUS), '')
                  + ISNULL(RTRIM(CLM_NTR), '')
                  + ISNULL(RTRIM(INJR_TYP), '')
                  + ISNULL(RTRIM(LAST_MOD), '')
                  + ISNULL(RTRIM(RES_RSN), '')
                  + ISNULL(RTRIM(RES_STATUS), '')
                  + ISNULL(RTRIM(CLM_RES), '')
                  + ISNULL(RTRIM(RES_TYP), '')
                  + ISNULL(RTRIM(ALAE), '')
                  + ISNULL(RTRIM(EXMNR), ''))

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



