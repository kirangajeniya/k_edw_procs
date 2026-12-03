-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMUC

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMUC
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMUC
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMUC Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMUC];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMUC]
		     (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[EMERGENT]
			   ,[NON_EMERGENT]
			   ,[PREVENTIVE]
			   ,[NUMBER_OF_DOCS]
			   ,[TOTAL_PHYSICIAN_FTE]
			   ,[NUMBER_OF_PA_MP]
			   ,[BED_EQUIVALENTS]
			   ,[SCHEDULE_CREDIT_DEBIT]
			   ,[EXPERIENCE_RATING_FACTOR]
			   ,[ACCREDITATION]
			   ,[NUMBER_OF_LOCATIONS]
			   ,[LIMIT_PL_IND]
			   ,[LIMIT_PL_AGG]
			   ,[LIMIT_GL_IND]
			   ,[LIMIT_GL_AGG]
			   ,[LIMIT_EBL_IND]
			   ,[LIMIT_EBL_AGG]
			   ,[LIMIT_REGPROC_IND]
			   ,[LIMIT_REGPROC_AGG]
			   ,[DEDUCTIBLE_PL]
			   ,[DEDUCTIBLE_GL]
			   ,[DEDUCTIBLE_EBL]
			   ,[DEDUCTIBLE_REGPROC]
			   ,[RETRODATE_PL]
			   ,[RETRODATE_GL]
			   ,[RETRODATE_EBL]
			   ,[LIMIT_POLICY_AGG]
			   ,[LIMIT_PRIV_PAT_CLAIM]
			   ,[RET_PRIV_PAT_CLAIM]
			   ,[DED_PROP_DAMAGE]
			)
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR 
				, st.[MMUC_SUBID] as SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[TRANSACTION_ID]
				, st.[USER_SESSION_ID]
				, st.[TIMESTAMP]
				, st.[EMERGENT]
				, st.[NON_EMERGENT]
				, st.[PREVENTIVE]
				, st.[NUMBER_OF_DOCS]
				, st.[TOTAL_PHYSICIAN_FTE]
				, st.[NUMBER_OF_PA_MP]
				, st.[BED_EQUIVALENTS]
				, st.[SCHEDULE_CREDIT_DEBIT]
				, st.[EXPERIENCE_RATING_FACTOR]
				, st.[ACCREDITATION]
				, st.[NUMBER_OF_LOCATIONS]
				, st.[LIMIT_PL_IND]
				, st.[LIMIT_PL_AGG]
				, st.[LIMIT_GL_IND]
				, st.[LIMIT_GL_AGG]
				, st.[LIMIT_EBL_IND]
				, st.[LIMIT_EBL_AGG]
				, st.[LIMIT_REGPROC_IND]
				, st.[LIMIT_REGPROC_AGG]
				, st.[DEDUCTIBLE_PL]
				, st.[DEDUCTIBLE_GL]
				, st.[DEDUCTIBLE_EBL]
				, st.[DEDUCTIBLE_REGPROC]
				, st.[RETRODATE_PL]
				, st.[RETRODATE_GL]
				, st.[RETRODATE_EBL]
				, st.[LIMIT_POLICY_AGG]
				, st.[LIMIT_PRIV_PAT_CLAIM]
				, st.[RET_PRIV_PAT_CLAIM]
				, st.[DED_PROP_DAMAGE]

		  FROM [AW_SRC].[darwin].[DW_POLICY_MMUC] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MMUC_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MMUC] y
							WHERE st.MMUC_SUBID = y.MMUC_SUBID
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
     
