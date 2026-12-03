-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_COVERED_FACILITIES

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_COVERED_FACILITIES
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_COVERED_FACILITIES
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_COVERED_FACILITIES Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/13/2015	 Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
      
***************************************************************************************************************************************/
     	
         SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
     	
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
             @vs_object_name VARCHAR(50)
     
         SET @vn_error = 0
         SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
             + OBJECT_NAME(@@PROCID)
         SET @vn_rows_processed = 0
         SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
     
         BEGIN TRY 
     
        	BEGIN TRANSACTION
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_COVERED_FACILITIES];

		INSERT INTO  [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_COVERED_FACILITIES]
		  (	
		  	[PLCY_NBR]
			   ,[SUBID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TIMESTAMP]
			   ,[FACILITY_NAME]
			   ,[FACILITY_ZIP_CODE]
			   ,[DATE_OPENED]
			   ,[HOURS_OF_OPERATION]
			   ,[ESTIMATED_GROSS_REVENUE]
			   ,[LASIK_SURGERY]
			   ,[ELECTIVE_ABORTIONS]
			   ,[BARIATRICS]
			   ,[NONE]
			   ,[LASIK_PRIOR_12]
			   ,[LASIK_NEXT_12]
			   ,[ELECTIVE_ABORTIONS_PRIOR_12]
			   ,[ELECTIVE_ABORTIONS_NEXT_12]
			   ,[CARDIAC_PRIOR_12]
			   ,[CARDIAC_NEXT_12]
			   ,[COLON_RECTAL_PRIOR_12]
			   ,[COLOR_RECTAL_NEXT_12]
			   ,[ENDOSCOPY_COLONOSCOPY_PRIOR_12]
			   ,[ENDOSCOPY_COLONOSCOPY_NEXT_12]
			   ,[DENTISTS_ORAL_SURGERY_PRIOR_12]
			   ,[DENTISTS_ORAL_SURGERY_NEXT_12]
			   ,[DERMATOLOGY_PRIOR_12]
			   ,[DERMATOLOGY_NEXT_12]
			   ,[ENDOCRINOLOGY_PRIOR_12]
			   ,[ENDOCRINOLOGY_NEXT_12]
			   ,[GASTROENTEROLOGY_PRIOR_12]
			   ,[GASTROENTEROLOGY_NEXT_12]
			   ,[GENERAL_SURGERY_PRIOR_12]
			   ,[GENERAL_SURGERY_NEXT_12]
			   ,[GYNECOLOGY_PRIOR_12]
			   ,[GYNECOLOGY_NEXT_12]
			   ,[HAND_SURGERY_PRIOR_12]
			   ,[HAND_SURGERY_NEXT_12]
			   ,[HEAD_NECK_SURGERY_PRIOR_12]
			   ,[HEAD_NECK_SURGERY_NEXT_12]
			   ,[NEOPLASTIC_SURGERY_PRIOR_12]
			   ,[NEOPLASTIC_SURGERY_NEXT_12]
			   ,[NEUROLOGY_PRIOR_12]
			   ,[NEUROLOGY_NEXT_12]
			   ,[OPTHALMOLOGY_PRIOR_12]
			   ,[OPTHALMOLOGY_NEXT_12]
			   ,[ORTHOPEDIC_PRIOR_12]
			   ,[ORTHOPEDIC_NEXT_12]
			   ,[EAR_NOSE_THROAT_PRIOR_12]
			   ,[EAR_NOST_THROAT_NEXT_12]
			   ,[PAIN_MANAGEMENT_PRIOR_12]
			   ,[PAIN_MANAGEMENT_NEXT_12]
			   ,[PLASTIC_COSMETIC_PRIOR_12]
			   ,[PLASTIC_COSMETIC_NEXT_12]
			   ,[PLASTIC_RECONSTRUCTIVE_PRIOR12]
			   ,[PLASTIC_RECONSTRUCTIVE_NEXT_12]
			   ,[PODIATRY_PRIOR_12]
			   ,[PODIATRY_NEXT_12]
			   ,[UROLOGY_PRIOR_12]
			   ,[UROLOGY_NEXT_12]
			   ,[VASCULAR_PRIOR_12]
			   ,[VASCULAR_NEXT_12]
			   ,[LIMIT_PER_CLAIM]
			   ,[LIMIT_AGGREGATE]
			   ,[PL_RETRO_DATE]
			   ,[GL_RETRO_DATE]
			   ,[REQUEST_SAME_EBL_RETRO_DATE]
			   ,[EBL_RETRO_DATE]
			   ,[LIMIT_PL_PER_CLAIM]
			   ,[LIMIT_PL_AGGREGATE]
			   ,[LIMIT_EBL_PER_CLAIM]
			   ,[LIMIT_EBL_AGGREGATE]
			   ,[LIMIT_GL_PER_CLAIM]
			   ,[LIMIT_GL_AGGREGATE]
			   ,[DED_PL]
			   ,[DED_EBL]
			   ,[DED_GL]
			   ,[FACILITY_PREMIUM]
			   ,[TPR_SUM_OF_PROCEDURES]
			   ,[TPR_RATING]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[SUBID]
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[DRAGON_OBJECT_ID]
			, st.[TIMESTAMP]
			, st.[FACILITY_NAME]
			, st.[FACILITY_ZIP_CODE]
			, st.[DATE_OPENED]
			, st.[HOURS_OF_OPERATION]
			, st.[ESTIMATED_GROSS_REVENUE]
			, st.[LASIK_SURGERY]
			, st.[ELECTIVE_ABORTIONS]
			, st.[BARIATRICS]
			, st.[NONE]
			, st.[LASIK_PRIOR_12]
			, st.[LASIK_NEXT_12]
			, st.[ELECTIVE_ABORTIONS_PRIOR_12]
			, st.[ELECTIVE_ABORTIONS_NEXT_12]
			, st.[CARDIAC_PRIOR_12]
			, st.[CARDIAC_NEXT_12]
			, st.[COLON_RECTAL_PRIOR_12]
			, st.[COLOR_RECTAL_NEXT_12]
			, st.[ENDOSCOPY_COLONOSCOPY_PRIOR_12]
			, st.[ENDOSCOPY_COLONOSCOPY_NEXT_12]
			, st.[DENTISTS_ORAL_SURGERY_PRIOR_12]
			, st.[DENTISTS_ORAL_SURGERY_NEXT_12]
			, st.[DERMATOLOGY_PRIOR_12]
			, st.[DERMATOLOGY_NEXT_12]
			, st.[ENDOCRINOLOGY_PRIOR_12]
			, st.[ENDOCRINOLOGY_NEXT_12]
			, st.[GASTROENTEROLOGY_PRIOR_12]
			, st.[GASTROENTEROLOGY_NEXT_12]
			, st.[GENERAL_SURGERY_PRIOR_12]
			, st.[GENERAL_SURGERY_NEXT_12]
			, st.[GYNECOLOGY_PRIOR_12]
			, st.[GYNECOLOGY_NEXT_12]
			, st.[HAND_SURGERY_PRIOR_12]
			, st.[HAND_SURGERY_NEXT_12]
			, st.[HEAD_NECK_SURGERY_PRIOR_12]
			, st.[HEAD_NECK_SURGERY_NEXT_12]
			, st.[NEOPLASTIC_SURGERY_PRIOR_12]
			, st.[NEOPLASTIC_SURGERY_NEXT_12]
			, st.[NEUROLOGY_PRIOR_12]
			, st.[NEUROLOGY_NEXT_12]
			, st.[OPTHALMOLOGY_PRIOR_12]
			, st.[OPTHALMOLOGY_NEXT_12]
			, st.[ORTHOPEDIC_PRIOR_12]
			, st.[ORTHOPEDIC_NEXT_12]
			, st.[EAR_NOSE_THROAT_PRIOR_12]
			, st.[EAR_NOST_THROAT_NEXT_12]
			, st.[PAIN_MANAGEMENT_PRIOR_12]
			, st.[PAIN_MANAGEMENT_NEXT_12]
			, st.[PLASTIC_COSMETIC_PRIOR_12]
			, st.[PLASTIC_COSMETIC_NEXT_12]
			, st.[PLASTIC_RECONSTRUCTIVE_PRIOR12]
			, st.[PLASTIC_RECONSTRUCTIVE_NEXT_12]
			, st.[PODIATRY_PRIOR_12]
			, st.[PODIATRY_NEXT_12]
			, st.[UROLOGY_PRIOR_12]
			, st.[UROLOGY_NEXT_12]
			, st.[VASCULAR_PRIOR_12]
			, st.[VASCULAR_NEXT_12]
			, st.[LIMIT_PER_CLAIM]
			, st.[LIMIT_AGGREGATE]
			, st.[PL_RETRO_DATE]
			, st.[GL_RETRO_DATE]
			, st.[REQUEST_SAME_EBL_RETRO_DATE]
			, st.[EBL_RETRO_DATE]
			, st.[LIMIT_PL_PER_CLAIM]
			, st.[LIMIT_PL_AGGREGATE]
			, st.[LIMIT_EBL_PER_CLAIM]
			, st.[LIMIT_EBL_AGGREGATE]
			, st.[LIMIT_GL_PER_CLAIM]
			, st.[LIMIT_GL_AGGREGATE]
			, st.[DED_PL]
			, st.[DED_EBL]
			, st.[DED_GL]
			, st.[FACILITY_PREMIUM]
			, st.[TPR_SUM_OF_PROCEDURES]
			, st.[TPR_RATING]

	FROM [AW_SRC].[darwin].[DW_POLICY_COVERED_FACILITIES] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'

	WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
								FROM  [AW_SRC].[darwin].[DW_POLICY_COVERED_FACILITIES] y
								WHERE st.SUBID = y.SUBID 
				)AND
				att_plcy.PLCY_NBR IS NOT NULL ; 


		
     		/*Gather info for etl_controller*/
     			
             SET @vn_rows_processed = ROWCOUNT_BIG()
             SET @vn_last_processed_event_id = SCOPE_IDENTITY()
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
             SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                               @vn_max_event_id)
                                              
             SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                            FROM     etl.dbo.DAY
                                            WHERE    today = 1
                                          )    
     
     		/*Update etl_controller:*/
                            
             EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                 @pn_rows_processed = @vn_rows_processed,
                 @pdt_data_datetime = @vdt_data_datetime,
                 @pdt_process_start_datetime = @vdt_process_start_datetime,
                 @pdt_process_end_datetime = @vdt_process_end_datetime,
                 @pn_error_number = @vn_error, @ps_comment = NULL,
                 @pn_max_processed_event_id = @vn_max_event_id						
     						
             COMMIT TRANSACTION 
     
         END TRY
     
         BEGIN CATCH
             
             IF @@TRANCOUNT > 0
                 BEGIN
                     ROLLBACK TRANSACTION;
                 END
     
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
     
             SET @vs_user_message = 'Error: Loading destination_table_name between '
                 + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
                 + CAST(@vn_max_event_id AS VARCHAR) + '.'
     
     		/*Update etl_controller:*/
     
             EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                 @pn_rows_processed = @vn_rows_processed,
                 @pdt_process_start_datetime = @vdt_process_start_datetime,
                 @pdt_data_datetime = @vdt_data_datetime,
                 @pdt_process_end_datetime = @vdt_process_end_datetime,
                 @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
                 @pn_max_processed_event_id = @vn_max_event_id
                 
     		/*Log error in error_log table */
     
             EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                 @object_name = @vs_object_name, @user_message = @vs_user_message,
                 @status = 0, @remedy = 'Contact EDW team'
     
     		/*Raise error to SQL Agent*/
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
     
         END CATCH	
     
