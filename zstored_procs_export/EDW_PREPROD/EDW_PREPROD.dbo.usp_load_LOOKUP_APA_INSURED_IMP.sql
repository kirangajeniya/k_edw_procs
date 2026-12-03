-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_APA_INSURED_IMP

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_APA_INSURED_IMP
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_APA_INSURED_IMP
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_APA_INSURED_IMP Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		08/18/2015	 Edwin I		Initial version.  
	**							Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.

	********************************************************************************************************************/
     	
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_APA_INSURED_IMP];	
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_APA_INSURED_IMP]
		     (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[APA_ACCID_ORIG]
		           ,[APA_ACCNAME]
		           ,[APA_SUBPOLICYNO]
		           ,[APA_SUBSTATUS]
		           ,[APA_SUBEFFDATE]
		           ,[APA_SUBEXPDATE]
		           ,[INS_NAME]
		           ,[INS_TYPE]
		           ,[INS_EFFDATE]
		           ,[INS_RETRODATE]
		           ,[MEMBER_TYPE]
		           ,[MIT]
		           ,[CHILD_ADOL_CRD]
		           ,[RM_CRD]
		           ,[NEW_GRAD_CRD]
		           ,[NEW_BUS_CRD]
		           ,[BIRTH_DATE]
		           ,[OTHER_STATE_1]
		           ,[OTHER_STATE_PCT_1]
		           ,[OTHER_STATE_2]
		           ,[OTHER_STATE_PCT_2]
		           ,[OTHER_STATE_3]
		           ,[OTHER_STATE_PCT_3]
		           ,[OTHER_STATE_4]
		           ,[OTHER_STATE_PCT_4]
		           ,[OTHER_STATE_5]
		           ,[OTHER_STATE_PCT_5]
		           ,[NEURO_PRAC_DEBIT]
		           ,[PREP_DISCOUNT]
		           ,[PART_TIME_DISC]
		           ,[CLAIMS_FEE_DISC]
		           ,[PRACT_SET_FACT]
		           ,[NATURE_SCOPE]
		           ,[GENERAL_FACT]
		           ,[NY_LICENSE]
		           ,[NY_CANCEL_RENEW]
		           ,[QUALITY_CARE]
		           ,[QUALITY_CARE_DESCRIP]
		           ,[PMC_ACTION]
		           ,[PMC_DESCRIP]
		           ,[MERIT_RATING]
		           ,[MERIT_RATING_DATE]
		           ,[BATCH_ID]
		           ,[UPLOAD_DATE]
			   ,[MEDICAL_DIR_COVERAGE]
			   ,[EXPERIENCE_FACTOR]
			   ,[QUALITY_MGT_FACTOR]
			   ,[LOCATION_FACTOR]
			   ,[AREA_OF_PRACTICE_FACTOR]
		 )
		SELECT 
			att_plcy.PLCY_NBR
		      , st.[SUBID]
		      , st.[APA_ACCID_ORIG]
		      , st.[APA_ACCNAME]
		      , st.[APA_SUBPOLICYNO]
		      , st.[APA_SUBSTATUS]
		      , st.[APA_SUBEFFDATE]
		      , st.[APA_SUBEXPDATE]
		      , st.[INS_NAME]
		      , st.[INS_TYPE]
		      , st.[INS_EFFDATE]
		      , st.[INS_RETRODATE]
		      , st.[MEMBER_TYPE]
		      , st.[MIT]
		      , st.[CHILD_ADOL_CRD]
		      , st.[RM_CRD]
		      , st.[NEW_GRAD_CRD]
		      , st.[NEW_BUS_CRD]
		      , st.[BIRTH_DATE]
		      , st.[OTHER_STATE_1]
		      , st.[OTHER_STATE_PCT_1]
		      , st.[OTHER_STATE_2]
		      , st.[OTHER_STATE_PCT_2]
		      , st.[OTHER_STATE_3]
		      , st.[OTHER_STATE_PCT_3]
		      , st.[OTHER_STATE_4]
		      , st.[OTHER_STATE_PCT_4]
		      , st.[OTHER_STATE_5]
		      , st.[OTHER_STATE_PCT_5]
		      , st.[NEURO_PRAC_DEBIT]
		      , st.[PREP_DISCOUNT]
		      , st.[PART_TIME_DISC]
		      , st.[CLAIMS_FEE_DISC]
		      , st.[PRACT_SET_FACT]
		      , st.[NATURE_SCOPE]
		      , st.[GENERAL_FACT]
		      , st.[NY_LICENSE]
		      , st.[NY_CANCEL_RENEW]
		      , st.[QUALITY_CARE]
		      , st.[QUALITY_CARE_DESCRIP]
		      , st.[PMC_ACTION]
		      , st.[PMC_DESCRIP]
		      , st.[MERIT_RATING]
		      , st.[MERIT_RATING_DATE]
		      , st.[BATCH_ID]
		      , st.[UPLOAD_DATE]
		      , st.[MEDICAL_DIR_COVERAGE]
		      , st.[EXPERIENCE_FACTOR]
		      , st.[QUALITY_MGT_FACTOR]
		      , st.[LOCATION_FACTOR]
		      , st.[AREA_OF_PRACTICE_FACTOR]
		      
		  FROM [AW_SRC].[darwin].[APA_INSURED_IMP] st
		  
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		

		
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
     
