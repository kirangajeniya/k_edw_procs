-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_tirs_clm_openbox_level_1


/*
SELECT * FROM aw_stg.cognos.map_tirs_clm;

SELECT TOP 10 * FROM edw_staging.[dbo].[TIRS_STG_CLM_CBE_Claim_LLYDS] WHERE TIRS_CLM_CD = 'LCL41380' ORDER BY CAST(CLM_CREATE_DT AS date) DESC--    -- latest records are from September? Assumed?
SELECT TOP 10 * FROM edw_preprod.cognos.att_tirs_clm WHERE END_DATE = '9999-12-31 00:00:00.000' AND TIRS_CLM_CD = 'LCL41380' ORDER BY TIRS_CLM_CD
--SELECT TOP 10 * FROM edw_preprod.dbo.att_tirs_clm WHERE END_DATE = '9999-12-31 00:00:00.000' AND TIRS_CLM_CD = 'LCL41380' ORDER BY TIRS_CLM_CD
SELECT * FROM edw_preprod.cognos.map_tirs_clm
WHERE END_DATE = '9999-12-31 00:00:00.000'
AND TIRS_CLM_CD LIKE 'LCL%'
AND TIRS_CLM_CD = 'LCL41380'
AND ASSM_CEDED != '$NOOID' -- will only see transactions
ORDER BY START_DATE DESC  -- 2016 is the latest?
*/

CREATE PROCEDURE cognos.[usp_stage_map_tirs_clm_openbox_level_1]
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

        TRUNCATE TABLE cognos.map_tirs_clm;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO cognos.[map_tirs_clm]
                ( claim_level ,
                  [be_id] ,
                  --clm ,
                  --CLM_SECT ,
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
	                [CNTY] ,
	                [CNTY_NAME] ,
	                [CNTY_CD] ,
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
	                [CITY] ,
	                [OLD_CLM_NBR] ,
	                [TRTY] ,
	                [CLMT] ,
	                [ZIP] ,
	                [PTNL_REC_AMT] ,
	                [TRIAL_YR] ,
	                [REINSTMT_AMT] ,
	                [INSRD] ,
	                [PLNTF_AGE] ,
	                [PAYEE] ,
	                [LOC] ,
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
	                [STT] ,
	                [STT_NAME] ,
	                [STT_CD] ,
	                [CTRY] ,
	                [CTRY_NAME] ,
	                [CTRY_CODE] ,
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
              -- a lot of these fields are not set for OB data, not sure yet if we will need the joins for TIRS data
              -- as TIRS data may be provided 'complete' from the Datalake for edw_preprod.cognos.map_tirs_clm
               SELECT  1 AS claim_level ,
                        tc.old_be_id AS be_id ,
                        --a_clm.old_be_id AS clm ,
                        --c_sec.old_be_id AS clm_sect ,
                        --a_clm.be_id AS be_id ,
                        --a_clm.be_id AS clm ,
                        --c_sec.be_id AS clm_sect ,
                        --'01/01/2008' AS START_DATE ,
						            tc.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE ,
	                      '11973104' AS TIRS_LOB , --Not Set for OB Entries, points to 'Uncoded' entry in edw_preprod.dbo.ATT_TIRS_LOB
	                      'Uncoded' AS TIRS_LOB_NAME ,
	                      '-9999' AS TIRS_LOB_CD ,
	                      '$NOOID' AS ASSM_CEDED ,  -- Not set at claim level 1, only at level 2 (transaction)
	                      'Not classified at this level' AS ASSM_CEDED_NAME ,
	                      'Not classified at this level' AS ASSM_CEDED_FLG_CD ,
	                      cat.old_be_id AS CLM_CAT , --set for very few assumed claims entries. Note there is no openbox specific assumed cat codes - OB uses TIRS cat codes.
	                      cat.BE_NAME AS CLM_CAT_NAME ,
						  isnull(c.CLM_CAT_CD,'-9999') AS CLM_CAT_CD ,
	                      '11962504' AS CNTY , --Not Set for OB Entries, points to 'Uncoded' entry in edw_preprod.dbo.ATT_CNTY
	                      'Uncoded' AS CNTY_NAME ,
	                      '-9999' AS CNTY_CD ,
	                      tc.old_be_id AS TIRS_CLM ,
	                      tc.BE_NAME AS TIRS_CLM_NAME ,
	                      tc.TIRS_CLM_CD AS TIRS_CLM_CD ,
	                      tc.DSP_TOT_AMT AS DSP_TOT_AMT ,
	                      tc.CEDNG_REF_NBR AS CEDNG_REF_NBR ,
	                      tc.PLCY_LMT AS PLCY_LMT ,
	                      tc.CRSS_REF_CLM_NBR AS CRSS_REF_CLM_NBR ,
	                      tc.CDNT_SHR_STLMT AS CDNT_SHR_STLMT ,
	                      tc.GRSS_STLMT_AMT AS GRSS_STLMT_AMT ,
	                      tc.BRKR_REF_NBR AS BRKR_REF_NBR ,
	                      tc.DSP_RES_AMT AS DSP_RES_AMT ,
	                      tc.CITY AS CITY ,
	                      tc.OLD_CLM_NBR AS OLD_CLM_NBR ,
	                      tc.TRTY AS TRTY ,
	                      tc.CLMT AS CLMT ,
	                      tc.ZIP AS ZIP ,
	                      tc.PTNL_REC_AMT AS PTNL_REC_AMT ,
	                      tc.TRIAL_YR AS TRIAL_YR ,
	                      tc.REINSTMT_AMT AS REINSTMT_AMT ,
	                      tc.INSRD AS INSRD ,
	                      tc.PLNTF_AGE AS PLNTF_AGE ,
	                      tc.PAYEE AS PAYEE ,
	                      tc.LOC AS LOC ,
	                      tc.PARENT_CLM_NBR AS PARENT_CLM_NBR ,
	                      tc.CLAIM_MASTER_ENTRY_DATE AS CLAIM_MASTER_ENTRY_DATE ,
	                      tc.CLAIM_CREATE_ID AS CLAIM_CREATE_ID ,
	                      tc.LOSS_DESC_TEXT AS LOSS_DESC_TEXT ,
	                      tc.DIARY_FREQUENCY AS DIARY_FREQUENCY ,
	                      tc.DIARY_EMPLOYEE_NAME AS DIARY_EMPLOYEE_NAME ,
	                      tc.DIARY_DUE_DATE_DT AS DIARY_DUE_DATE_DT ,
	                      '$NOOID' AS CLM_TXN , -- Not set at claim level 1, only at level 2 (transaction)
	                      'Not classified at this level' AS CLM_TXN_NAME ,
	                      'Not classified at this level' AS CLM_TXN_CD ,
	                      'Not classified at this level' AS OFFST_TRANS_NBR ,
	                      'Not classified at this level' AS SUN_EXPRT_FLG ,
	                      'Not classified at this level' AS US_EXCH_RATE ,
	                      'Not classified at this level' AS CRTD_ID ,
	                      'Not classified at this level' AS CEDED_TRTY ,
	                      'Not classified at this level' AS RECON_KEY ,
	                      'Not classified at this level' AS LMT_EXCH_RATE ,
	                      'Not classified at this level' AS TCH_ID ,
	                      'Not classified at this level' AS SYS_SRC_TXT ,
	                      '11961064' AS STT ,
	                      'Uncoded' AS STT_NAME ,
	                      '-9999' AS STT_CD ,
	                      '11960904' AS CTRY ,
	                      'Uncoded' AS CTRY_NAME ,
	                      '-9999' AS CTRY_CODE ,
	                      --'120063712' AS RPRT_OFF ,  -- hard coded to London Lloyds - seems more correct than 'Latin America'... id from EDW_PREPROD.dbo.ATT_RPRT_OFF
						  '119762136' AS RPRT_OFF ,  -- hard coded to London Lloyds - seems more correct than 'Latin America'... id from EDW_PREPROD.dbo.ATT_RPT_OFF
	                      'AWAC London Lloyds' AS RPRT_OFF_NAME ,
	                      'LLY' AS RPRT_OFF_CD ,
	                      '11968704' AS LIAB_ASSMNT ,
	                      'Uncoded' AS LIAB_ASSMNT_NAME ,
	                      '-9999' AS LIAB_ASSMNT_CD ,
	                      '$NOOID' AS CLM_PLCY_TYP ,
	                      'Not classified at this level' AS CLM_PLCY_TYP_NAME ,
	                      'Not classified at this level' AS CLM_PLCY_TYP_CD ,
	                      '11972009' AS TIRS_CLM_TYP ,
	                      'Uncoded' AS TIRS_CLM_TYP_NAME ,
	                      '-9999' AS TIRS_CLM_TYP_CD ,
	                      '11966214' AS FNL_DSP ,
	                      'Uncoded' AS FNL_DSP_NAME ,
	                      '-9999' AS FNL_DSP_CD ,
	                      '11970924' AS TIRS_CLM_STATUS ,
	                      'Uncoded' AS TIRS_CLM_STATUS_CD_NAME ,
	                      '-9999' AS TIRS_CLM_STATUS_CD ,
	                      '11957814' AS CLM_NTR ,
	                      'Uncoded' AS CLM_NTR_NAME ,
	                      '-9999' AS CLM_NTR_CD ,
	                      '11967304' AS INJR_TYP ,
	                      'Uncoded' AS INJR_TYP_NAME ,
	                      '-9999' AS INJR_TYP_CD ,
	                      '11967614' AS LAST_MOD ,
	                      'Uncoded' AS LAST_MOD_NAME ,
	                      '-9999' AS LAST_MOD_CD ,
	                      '11969804' AS RES_RSN ,
	                      'Uncoded' AS RES_RSN_NAME ,
	                      '-9999' AS RES_RSN_CD ,
	                      '11969824' AS RES_STATUS ,
	                      'Uncoded' AS RES_STATUS_NAME ,
	                      '-9999' AS RES_STATUS_CD ,
	                      '11959814' AS CLM_RES ,
	                      'Uncoded' AS CLM_RES_NAME ,
	                      '-9999' AS CLM_RES_CD ,
	                      '11970904' AS RES_TYP ,
	                      'Uncoded' AS RES_TYP_NAME ,
	                      '-9999' AS RES_TYP_CD ,
	                      '11955514' AS ALAE ,
	                      'Uncoded' AS ALAE_NAME ,
	                      '-9999' AS ALAE_CD ,
	                      '11965114' AS EXMNR ,
	                      'Uncoded' AS EXMNR_NAME ,
	                      '-9999' AS EXMNR_CD
                        ,1 AS source_key  -- openbox
						FROM EDW_Staging.openbox.ClaimAssumed c
                        JOIN EDW_PREPROD.cognos.att_tirs_clm tc ON tc.TIRS_CLM_CD = c.TIRS_CLM_CD
                                                              AND tc.end_date > @run_date
                                                              AND tc.start_date <= @run_date
						LEFT JOIN EDW_PREPROD.cognos.att_clm_cat cat
						 ON isnull(cat.CLM_CAT_CD,'-9999') = isnull(c.CLM_CAT_CD,'-9999')  
						 AND cat.end_date > @run_date
						 AND cat.start_date <= @run_date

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



