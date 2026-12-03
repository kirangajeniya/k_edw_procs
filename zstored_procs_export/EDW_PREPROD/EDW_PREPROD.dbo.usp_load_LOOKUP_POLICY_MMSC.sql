-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMSC

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMSC
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMSC
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMSC Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/30/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMSC];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMSC]
		      (
			   [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[MMSC_AGG_LMT_OF_LIAB]
			   ,[MMSC_AGG_EMP_BEN_LMT_OF_LIAB]
			   ,[MMSC_IND_EMP_BEN_LMT_OF_LIAB]
			   ,[MMSC_DED_AGG_GEN_LIAB]
			   ,[MMSC_AGG_GEN_LMT_OF_LIAB]
			   ,[MMSC_DED_AGG_IND_GEN_LIAB]
			   ,[MMSC_IND_GEN_LMT_OF_LIAB]
			   ,[MMSC_AGG_PROF_LMT_OF_LIAB]
			   ,[MMSC_DED_IND_PROF_LIAB]
			   ,[MMSC_IND_PROF_LMT_OF_LIAB]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[MMSC_DED_EMP_BEN_AGG_LIAB]
			   ,[MMSC_DED_EMP_BEN_IND_LIAB]
			   ,[MMSC_DED_AGG_PRO_LIAB]
			   ,[TIMESTAMP]
			   ,[BED_EQUIVALENTS]
			   ,[PROCEDURES_CARDIAC]
			   ,[PROCEDURES_COLON]
			   ,[PROCEDURES_ENDOSCOPY]
			   ,[PROCEDURES_DENTISTS]
			   ,[PROCEDURES_DERMATOLOGY]
			   ,[PROCEDURES_ENDOCRINOLOGY]
			   ,[PROCEDURES_GASTROENTEROLOGY]
			   ,[PROCEDURES_GENERALSURGERY]
			   ,[PROCEDURES_GYNECOLOGY]
			   ,[PROCEDURES_HANDSURGERY]
			   ,[PROCEDURES_HEADNECKSURGERY]
			   ,[PROCEDURES_NEOPLASTICSURGERY]
			   ,[PROCEDURES_NEUROLOGY]
			   ,[PROCEDURES_OPHTHALMOLOGY]
			   ,[PROCEDURES_ORTHOPEDIC]
			   ,[PROCEDURES_EARNOSETHROAT]
			   ,[PROCEDURES_PAINMGMT]
			   ,[PROCEDURES_PLASTICSURGERY]
			   ,[PROCEDURES_PODIATRISTS]
			   ,[PROCEDURES_UROLOGY]
			   ,[PROCEDURES_VASCULAR]
			   ,[MANUAL_PREMIUM]
			   ,[SCHEDULE_CREDITDEBIT]
			   ,[EXPERIENCE_RATING_FACTOR]
			   ,[PROCEDURE_ADJUSTMENT_FACTOR]
			   ,[ACCREDITATION]
			   ,[COUNTY]
			   ,[TOTAL_REVENUES]
			   ,[LIMIT_PRIV_PAT_CLAIM]
			   ,[RET_PRIV_PAT_CLAIM]
			   ,[DED_PROP_DAMAGE]
			)
			SELECT 
				 att_plcy.PLCY_NBR as PLCY_NBR 
				  , st.[MMSC_SUBID] AS SUBID 
				  , st.[DRAGON_OBJECT_ID]
				  , st.[MMSC_AGG_LMT_OF_LIAB]
				  , st.[MMSC_AGG_EMP_BEN_LMT_OF_LIAB]
				  , st.[MMSC_IND_EMP_BEN_LMT_OF_LIAB]
				  , st.[MMSC_DED_AGG_GEN_LIAB]
				  , st.[MMSC_AGG_GEN_LMT_OF_LIAB]
				  , st.[MMSC_DED_AGG_IND_GEN_LIAB]
				  , st.[MMSC_IND_GEN_LMT_OF_LIAB]
				  , st.[MMSC_AGG_PROF_LMT_OF_LIAB]
				  , st.[MMSC_DED_IND_PROF_LIAB]
				  , st.[MMSC_IND_PROF_LMT_OF_LIAB]     
				  , st.[TRANSACTION_ID]
				  , st.[USER_SESSION_ID]
				  , st.[MMSC_DED_EMP_BEN_AGG_LIAB]
				  , st.[MMSC_DED_EMP_BEN_IND_LIAB]
				  , st.[MMSC_DED_AGG_PRO_LIAB]
				  , st.[TIMESTAMP]
				  , st.[BED_EQUIVALENTS]
				  , st.[PROCEDURES_CARDIAC]
				  , st.[PROCEDURES_COLON]
				  , st.[PROCEDURES_ENDOSCOPY]
				  , st.[PROCEDURES_DENTISTS]
				  , st.[PROCEDURES_DERMATOLOGY]
				  , st.[PROCEDURES_ENDOCRINOLOGY]
				  , st.[PROCEDURES_GASTROENTEROLOGY]
				  , st.[PROCEDURES_GENERALSURGERY]
				  , st.[PROCEDURES_GYNECOLOGY]
				  , st.[PROCEDURES_HANDSURGERY]
				  , st.[PROCEDURES_HEADNECKSURGERY]
				  , st.[PROCEDURES_NEOPLASTICSURGERY]
				  , st.[PROCEDURES_NEUROLOGY]
				  , st.[PROCEDURES_OPHTHALMOLOGY]
				  , st.[PROCEDURES_ORTHOPEDIC]
				  , st.[PROCEDURES_EARNOSETHROAT]
				  , st.[PROCEDURES_PAINMGMT]
				  , st.[PROCEDURES_PLASTICSURGERY]
				  , st.[PROCEDURES_PODIATRISTS]
				  , st.[PROCEDURES_UROLOGY]
				  , st.[PROCEDURES_VASCULAR]
				  , st.[MANUAL_PREMIUM]
				  , st.[SCHEDULE_CREDITDEBIT]
				  , st.[EXPERIENCE_RATING_FACTOR]
				  , st.[PROCEDURE_ADJUSTMENT_FACTOR]
				  , st.[ACCREDITATION]
				  , st.[COUNTY]
				  , st.[TOTAL_REVENUES]
				  , st.[LIMIT_PRIV_PAT_CLAIM]
				  , st.[RET_PRIV_PAT_CLAIM]
				  , st.[DED_PROP_DAMAGE]

			FROM [AW_SRC].[darwin].[DW_POLICY_MMSC] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.MMSC_SUBID
					AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MMSC] y
						WHERE st.MMSC_SUBID = y.MMSC_SUBID
						)
				AND att_plcy.PLCY_NBR IS NOT NULL ;






		
		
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
     
