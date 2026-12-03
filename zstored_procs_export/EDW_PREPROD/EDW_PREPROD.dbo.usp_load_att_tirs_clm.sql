-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_tirs_clm


-- DROP PROCEDURE dbo.usp_load_att_tirs_clm2
CREATE  PROCEDURE dbo.usp_load_att_tirs_clm
AS
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP; 	
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='ri_att_date' AND  is_active = 1
    
	BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 
            
            MERGE dbo.att_tirs_clm t
            USING
                ( SELECT    be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            TIRS_CLM_CD, 
                            CLMT, 
                            INSRD, 
                            PARENT_CLM_NBR, 
                            CEDNG_REF_NBR, 
                            BRKR_REF_NBR, 
                            PLCY_LMT, 
                            LOC, 
                            CITY, 
                            ZIP, 
                            PLNTF_AGE, 
                            TRIAL_YR, 
                            OLD_CLM_NBR, 
                            REINSTMT_AMT, 
                            TRTY, 
                            PAYEE, 
                            DIARY_FREQUENCY, 
                            DIARY_EMPLOYEE_NAME, 
                            CRSS_REF_CLM_NBR, 
                            GRSS_STLMT_AMT, 
                            CDNT_SHR_STLMT, 
                            PTNL_REC_AMT, 
                            DSP_TOT_AMT, 
                            DSP_RES_AMT, 
                            DIARY_DUE_DATE_DT, 
                            DIARY_DUE_DATE, 
                            CLAIM_MASTER_ENTRY_DATE, 
                            CLAIM_CREATE_ID, 
                            LOSS_DESC_TEXT, 
                            old_be_id
                  FROM      cognos.att_tirs_clm
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
                  AND       START_DATE >= @v_last_good_build_date-2
                  --AND TIRS_CLM_CD IN ('LCL19133')  -- 320801814
                ) AS s
            --ON t.BE_ID COLLATE DATABASE_DEFAULT = s.old_be_id 
            --ON t.BE_ID = CAST(s.old_be_id  as varchar(10))
            ON t.BE_ID = s.old_be_id
            AND t.end_date = s.end_date  -- this is important, we only want to update the current version to the dbo record, can get a insert duplicate key index error otherwise
            WHEN MATCHED --AND s.START_DATE >= @v_last_good_build_date 
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%')  -- we want to be able to update all records, not just those loaded by edw2
                THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
						             TIRS_CLM_CD = s.TIRS_CLM_CD, 
                         CLMT = s.CLMT, 
                         INSRD = s.INSRD, 
                         PARENT_CLM_NBR = s.PARENT_CLM_NBR, 
                         CEDNG_REF_NBR = s.CEDNG_REF_NBR, 
                         BRKR_REF_NBR = s.BRKR_REF_NBR,
                         PLCY_LMT = s.PLCY_LMT, 
                         LOC = s.LOC, 
                         CITY = s.CITY, 
                         ZIP = s.ZIP, 
                         PLNTF_AGE = s.PLNTF_AGE, 
                         TRIAL_YR = s.TRIAL_YR, 
                         OLD_CLM_NBR = s.OLD_CLM_NBR, 
                         REINSTMT_AMT = s.REINSTMT_AMT, 
                         TRTY = s.TRTY, 
                         PAYEE = s.PAYEE, 
                         DIARY_FREQUENCY = s.DIARY_FREQUENCY, 
                         DIARY_EMPLOYEE_NAME = s.DIARY_EMPLOYEE_NAME, 
                         CRSS_REF_CLM_NBR = s.CRSS_REF_CLM_NBR, 
                         GRSS_STLMT_AMT = s.GRSS_STLMT_AMT, 
                         CDNT_SHR_STLMT = s.CDNT_SHR_STLMT, 
                         PTNL_REC_AMT = s.PTNL_REC_AMT, 
                         DSP_TOT_AMT = s.DSP_TOT_AMT, 
                         DSP_RES_AMT = s.DSP_RES_AMT, 
                         DIARY_DUE_DATE_DT = s.DIARY_DUE_DATE_DT, 
                         DIARY_DUE_DATE = s.DIARY_DUE_DATE, 
                         CLAIM_MASTER_ENTRY_DATE = s.CLAIM_MASTER_ENTRY_DATE, 
                         CLAIM_CREATE_ID = s.CLAIM_CREATE_ID, 
                         LOSS_DESC_TEXT = s.LOSS_DESC_TEXT
                 
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         TIRS_CLM_CD, 
                         CLMT, 
                         INSRD, 
                         PARENT_CLM_NBR, 
                         CEDNG_REF_NBR, 
                         BRKR_REF_NBR, 
                         PLCY_LMT, 
                         LOC, 
                         CITY, 
                         ZIP, 
                         PLNTF_AGE, 
                         TRIAL_YR, 
                         OLD_CLM_NBR, 
                         REINSTMT_AMT, 
                         TRTY, 
                         PAYEE, 
                         DIARY_FREQUENCY, 
                         DIARY_EMPLOYEE_NAME, 
                         CRSS_REF_CLM_NBR, 
                         GRSS_STLMT_AMT, 
                         CDNT_SHR_STLMT, 
                         PTNL_REC_AMT, 
                         DSP_TOT_AMT, 
                         DSP_RES_AMT, 
                         DIARY_DUE_DATE_DT, 
                         DIARY_DUE_DATE, 
                         CLAIM_MASTER_ENTRY_DATE, 
                         CLAIM_CREATE_ID, 
                         LOSS_DESC_TEXT
                       )
                VALUES ( s.old_be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.TIRS_CLM_CD, 
                         s.CLMT, 
                         s.INSRD, 
                         s.PARENT_CLM_NBR, 
                         s.CEDNG_REF_NBR, 
                         s.BRKR_REF_NBR, 
                         s.PLCY_LMT, 
                         s.LOC, 
                         s.CITY, 
                         s.ZIP, 
                         s.PLNTF_AGE, 
                         s.TRIAL_YR, 
                         s.OLD_CLM_NBR, 
                         s.REINSTMT_AMT, 
                         s.TRTY, 
                         s.PAYEE, 
                         s.DIARY_FREQUENCY, 
                         s.DIARY_EMPLOYEE_NAME, 
                         s.CRSS_REF_CLM_NBR, 
                         s.GRSS_STLMT_AMT, 
                         s.CDNT_SHR_STLMT, 
                         s.PTNL_REC_AMT, 
                         s.DSP_TOT_AMT, 
                         s.DSP_RES_AMT, 
                         s.DIARY_DUE_DATE_DT, 
                         s.DIARY_DUE_DATE, 
                         s.CLAIM_MASTER_ENTRY_DATE, 
                         s.CLAIM_CREATE_ID, 
                         s.LOSS_DESC_TEXT
                       );
                       
        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/
        
		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.att_tirs_clm failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
