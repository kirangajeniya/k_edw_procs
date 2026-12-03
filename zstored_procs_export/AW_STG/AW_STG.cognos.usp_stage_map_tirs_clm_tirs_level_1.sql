-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_tirs_clm_tirs_level_1


CREATE PROCEDURE cognos.[usp_stage_map_tirs_clm_tirs_level_1]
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
                 
               SELECT  1 AS claim_level ,
                        tc.old_be_id AS be_id ,
						tc.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE ,
	                      tl.old_be_id AS TIRS_LOB ,
	                      tl.be_name AS TIRS_LOB_NAME ,
	                      c.TIRS_LOB_CD AS TIRS_LOB_CD ,
						  ac.old_be_id AS ASSM_CEDED ,
						  ac.be_name AS ASSM_CEDED_NAME ,
						  c.ASSM_CEDED_FLG_CD AS ASSM_CEDED_FLG_CD , 

	                      cat.old_be_id AS CLM_CAT , --Not Set for OB Entries, points to 'Uncoded' entry in edw_preprod.dbo.ATT_CLM_CAT
	                      cat.be_name AS CLM_CAT_NAME ,
	                      c.CLM_CAT_CD AS CLM_CAT_CD , 
                        
	                      tc.LOC AS LOC ,						  
						  cnty.old_be_id AS CNTY ,
						  TRIM(cnty.be_name) AS CNTY_NAME ,
						  cnty.cnty_cd AS CNTY_CD , 						  
                          NULLIF(tc.CITY,'') AS CITY ,

						  stt.old_be_id AS STT ,
						  stt.be_name AS STT_NAME ,
						  c.stt_cd AS STT_CD ,   						  
	                      tc.ZIP AS ZIP ,
	                      ctry.old_be_id AS CTRY ,
	                      ctry.be_name AS CTRY_NAME ,
	                      c.CTRY_CD AS CTRY_CODE ,

	                      tc.old_be_id AS TIRS_CLM ,
	                      tc.BE_NAME AS TIRS_CLM_NAME ,
	                      c.TIRS_CLM_CD AS TIRS_CLM_CD ,

	                      tc.DSP_TOT_AMT AS DSP_TOT_AMT ,
	                      tc.CEDNG_REF_NBR AS CEDNG_REF_NBR ,
	                      tc.PLCY_LMT AS PLCY_LMT ,
	                      tc.CRSS_REF_CLM_NBR AS CRSS_REF_CLM_NBR ,
	                      tc.CDNT_SHR_STLMT AS CDNT_SHR_STLMT ,
	                      tc.GRSS_STLMT_AMT AS GRSS_STLMT_AMT ,
	                      tc.BRKR_REF_NBR AS BRKR_REF_NBR ,
	                      tc.DSP_RES_AMT AS DSP_RES_AMT ,

	                      tc.OLD_CLM_NBR AS OLD_CLM_NBR ,
						  tc.TRTY AS TRTY ,   
	                      tc.CLMT AS CLMT ,

	                      tc.PTNL_REC_AMT AS PTNL_REC_AMT ,
	                      tc.TRIAL_YR AS TRIAL_YR ,
	                      tc.REINSTMT_AMT AS REINSTMT_AMT ,
	                      tc.INSRD AS INSRD ,
	                      tc.PLNTF_AGE AS PLNTF_AGE ,
	                      tc.PAYEE AS PAYEE ,

	                      tc.PARENT_CLM_NBR ,
	                      tc.CLAIM_MASTER_ENTRY_DATE,
						  c.CLM_CREATE_ID AS CLAIM_CREATE_ID ,
	                      tc.LOSS_DESC_TEXT A,
	                      tc.DIARY_FREQUENCY  ,
	                      tc.DIARY_EMPLOYEE_NAME,
	                      tc.DIARY_DUE_DATE_DT ,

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
						  
						  ro.old_be_id AS RPRT_OFF ,
						  ro.be_name AS RPRT_OFF_NAME ,
						  c.rprt_off_cd AS RPRT_OFF_CD ,  

						  cla.old_be_id AS LIAB_ASSMNT ,
	                      cla.BE_NAME AS LIAB_ASSMNT_NAME ,
	                      c.LIAB_ASSMNT_CD AS LIAB_ASSMNT_CD , 

	                      cpt.old_be_id AS CLM_PLCY_TYP ,
	                      cpt.be_name AS CLM_PLCY_TYP_NAME ,
	                      c.CLM_PLCY_TYP_CD ,

	                      ct.old_be_id AS TIRS_CLM_TYP ,
	                      ct.be_name AS TIRS_CLM_TYP_NAME ,
	                      c.TIRS_CLM_TYP_CD ,

	                      afd.old_be_id AS FNL_DSP ,
	                      afd.BE_NAME AS FNL_DSP_NAME ,
	                      c.FNL_DSP_CD,  

	                      tcs.old_be_id AS TIRS_CLM_STATUS ,
                        tcs.be_name AS TIRS_CLM_STATUS_CD_NAME ,
                        c.TIRS_CLM_STATUS_CD ,

	                      cn.old_be_id AS CLM_NTR ,
	                      cn.be_name AS CLM_NTR_NAME ,
	                      c.CLM_NTR_CD ,

	                      ci.old_be_id AS INJR_TYP ,
                        ci.be_name AS INJR_TYP_NAME ,
	                      c.INJR_TYP_CD ,

	                      usr.old_be_id AS LAST_MOD ,
	                      usr.be_name AS LAST_MOD_NAME , 
	                      c.[LAST_MOD_CD] AS LAST_MOD_CD ,  
						  
	                      '11969804' AS RES_RSN , -- not populated
	                      'Uncoded' AS RES_RSN_NAME ,
	                      c.RES_RSN_CD , 

	                      '11969824' AS RES_STATUS , -- not populated
	                      'Uncoded' AS RES_STATUS_NAME ,
	                      c.RES_STATUS_CD ,

	                      '11959814' AS CLM_RES , -- not populated
	                      'Uncoded' AS CLM_RES_NAME ,
	                      c.CLM_RES_CD  ,

	                      '11970904' AS RES_TYP , -- not populated
	                      'Uncoded' AS RES_TYP_NAME ,
	                      c.RES_TYP_CD , 						 

						  alae.old_be_id AS ALAE ,
						  alae.be_name AS ALAE_NAME ,
						  c.alae_cd AS ALAE_CD ,   
						  
	                      examiners.old_be_id AS EXMNR ,
	                      examiners.be_name  AS EXMNR_NAME ,
	                      c.EXMNR_CD
                        , CAST(4 AS TINYINT) AS source_key -- TIRS
				FROM edw_staging.tirs.claims c

                JOIN EDW_PREPROD.cognos.att_tirs_clm tc ON tc.TIRS_CLM_CD = c.TIRS_CLM_CD
                                                      AND tc.end_date > @run_date
                                                      AND tc.start_date <= @run_date

                JOIN EDW_PREPROD.cognos.att_tirs_lob tl ON tl.TIRS_LOB_CD = c.TIRS_LOB_CD
                                                      AND tl.end_date > @run_date
                                                      AND tl.start_date <= @run_date
                
                LEFT JOIN EDW_PREPROD.cognos.att_clm_cat cat
                 ON cat.CLM_CAT_CD = c.CLM_CAT_CD
                 AND cat.end_date > @run_date
                 AND cat.start_date <= @run_date
                
                LEFT JOIN EDW_PREPROD.cognos.att_ctry ctry
                 ON ctry.CTRY_CODE = c.CTRY_CD
                 AND ctry.end_date > @run_date
                 AND ctry.start_date <= @run_date
                
                LEFT JOIN EDW_PREPROD.cognos.att_clm_plcy_typ cpt
                 ON cpt.CLM_PLCY_TYP_CD = c.CLM_PLCY_TYP_CD
                 AND cpt.end_date > @run_date
                 AND cpt.start_date <= @run_date

                LEFT JOIN EDW_PREPROD.cognos.att_tirs_clm_typ ct
                 ON ct.TIRS_CLM_TYP_CD = c.TIRS_CLM_TYP_CD
                 AND ct.end_date > @run_date
                 AND ct.start_date <= @run_date

                LEFT JOIN EDW_PREPROD.cognos.att_clm_ntr cn
                 ON cn.CLM_NTR_CD = c.CLM_NTR_CD
                 AND cn.end_date > @run_date
                 AND cn.start_date <= @run_date

                LEFT JOIN EDW_PREPROD.cognos.att_injr_typ ci
                 ON ci.INJR_TYP_CD = c.INJR_TYP_CD
                 AND ci.end_date > @run_date
                 AND ci.start_date <= @run_date

                LEFT JOIN EDW_PREPROD.cognos.att_exmnr examiners
                 ON examiners.EXMNR_CD = c.EXMNR_CD
                 AND examiners.end_date > @run_date
                 AND examiners.start_date <= @run_date

                LEFT JOIN EDW_PREPROD.cognos.att_tirs_clm_status_cd tcs
                 ON tcs.TIRS_CLM_STATUS_CD = c.TIRS_CLM_STATUS_CD
                 AND tcs.end_date > @run_date
                 AND tcs.start_date <= @run_date
				 
				LEFT JOIN EDW_PREPROD.cognos.att_stt stt  
				 ON c.STT_CD = stt.STT_CD
				 AND stt.end_date > @run_date
				 AND stt.start_date <= @run_date
				 
				LEFT JOIN EDW_PREPROD.cognos.att_cnty cnty   
				 ON cnty.CNTY_CD = c.CNTY_CD
				 AND cnty.end_date > @run_date
				 AND cnty.start_date <= @run_date
				 
				LEFT JOIN EDW_PREPROD.cognos.att_rpt_off ro   
				 ON ro.RPT_OFF_CD = c.RPRT_OFF_CD
				 AND ro.end_date > @run_date
				 AND ro.start_date <= @run_date
				 
				LEFT JOIN EDW_PREPROD.cognos.att_assm_ceded ac  
				 ON c.ASSM_CEDED_FLG_CD = ac.ASSM_CEDED_FLG_CD
				 AND ac.end_date > @run_date
				 AND ac.start_date <= @run_date
				 
                 LEFT JOIN EDW_PREPROD.cognos.ATT_ALAE alae
                 ON c.ALAE_CD = alae.ALAE_CD
                  AND alae.end_date > @run_date
                  AND alae.start_date <= @run_date				 

				  LEFT JOIN edw_preprod.cognos.att_liab_assmnt cla
				  ON c.LIAB_ASSMNT_CD = cla.LIAB_ASSMNT_CD
                  AND cla.end_date > @run_date
                  AND cla.start_date <= @run_date
				  
				  LEFT JOIN edw_preprod.cognos.ATT_FNL_DSP afd
				  ON c.FNL_DSP_CD = afd.FNL_DSP_CD 
                  AND afd.end_date > @run_date
                  AND afd.start_date <= @run_date

				  LEFT JOIN edw_preprod.cognos.att_last_mod usr
				  ON c.LAST_MOD_CD = usr.LAST_MOD_CD 
                  AND usr.end_date > @run_date
                  AND usr.start_date <= @run_date			  
				  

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



