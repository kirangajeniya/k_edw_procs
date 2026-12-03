-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMMF

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMMF
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMMF
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMMF Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/29/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMMF];
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMMF]
		     (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[LIMIT_PL_IND]
			   ,[LIMIT_PL_AGG]
			   ,[LIMIT_GL_BIPD]
			   ,[LIMIT_GL_PAI]
			   ,[LIMIT_GL_PCOH]
			   ,[LIMIT_GL_FD]
			   ,[LIMIT_GL_AGG]
			   ,[LIMIT_EBL_IND]
			   ,[LIMIT_EBL_AGG]
			   ,[LIMIT_SM_IND]
			   ,[LIMIT_SM_AGG]
			   ,[LIMIT_EPL_IND]
			   ,[LIMIT_EPL_AGG]
			   ,[LIMIT_AGG]
			   ,[LIMIT_DISCPROD_IND]
			   ,[LIMIT_DISCPROD_AGG]
			   ,[LIMIT_LOSTEARNINGS_IND]
			   ,[LIMIT_LOSTEARNINGS_AGG]
			   ,[LIMIT_MEDICALPAYMENTS]
			   ,[DED_PL_IND]
			   ,[DED_PL_AGG]
			   ,[DED_GL_IND]
			   ,[DED_GL_AGG]
			   ,[DED_EBL_IND]
			   ,[DED_EBL_AGG]
			   ,[DED_SM_IND]
			   ,[DED_SM_AGG]
			   ,[DED_EPL_IND]
			   ,[DED_EPL_AGG]
			   ,[DED_DISCPROD]
			   ,[RETRODATE_PL]
			   ,[RETRODATE_GL]
			   ,[RETRODATE_EBL]
			   ,[RETRODATE_SM]
			   ,[RETRODATE_EPL]
			   ,[BED_EQUIVALENTS]
			   ,[EXPERIENCE_RATING_FACTOR]
			   ,[MANUAL_PREMIUM]
			   ,[EPL_PREMIUM]
			   ,[SCHEDULE_CREDIT_DEBIT]
			   ,[RECEIPTS]
			   ,[VISITS]
			   ,[BEDS]
			   ,[TRANSPORTS]
			   ,[DONATIONS]
			   ,[STAFF]
			   ,[FULL_TIME_EMPLOYEES]
			   ,[PART_TIME_EMPLOYEES]
			   ,[ERP_PERIOD]
			   ,[ERP_PCT]
			   ,[LIMIT_LOSTEARNINGS_PER_OTHER]
			   ,[LIMIT_LOSTEARNINGS_PER_AGG]
			   ,[LIMIT_LOSTEARNINGS_PER_DOC]
			   ,[LIMIT_OTHER_IND]
			   ,[LIMIT_OTHER_AGG]
			   ,[LIMIT_UMB_ATT]
			   ,[RETAINED_AMOUNT]
			   ,[LIMIT_BUF_IND]
			   ,[LIMIT_BUF_AGG]
			   ,[PRIMARY_EXCESS_UMBRELLA]
			   ,[LIMIT_EXCESS_IND]
			   ,[LIMIT_EXCESS_AGG]
			   ,[EXCESS_ATT_PT]
			   ,[EXCESS_UNDER_RET]
			   ,[LIMIT_PRIV_PAT_CLAIM]
			   ,[RET_PRIV_PAT_CLAIM]
			   ,[DED_PROP_DAMAGE]
		)
		SELECT 
		att_plcy.PLCY_NBR as PLCY_NBR 
		, st.[MMMF_SUBID] as SUBID
		, st.[DRAGON_OBJECT_ID]
		, st.[TRANSACTION_ID]
		, st.[USER_SESSION_ID]
		, st.[TIMESTAMP]
		, st.[LIMIT_PL_IND]
		, st.[LIMIT_PL_AGG]
		, st.[LIMIT_GL_BIPD]
		, st.[LIMIT_GL_PAI]
		, st.[LIMIT_GL_PCOH]
		, st.[LIMIT_GL_FD]
		, st.[LIMIT_GL_AGG]
		, st.[LIMIT_EBL_IND]
		, st.[LIMIT_EBL_AGG]
		, st.[LIMIT_SM_IND]
		, st.[LIMIT_SM_AGG]
		, st.[LIMIT_EPL_IND]
		, st.[LIMIT_EPL_AGG]
		, st.[LIMIT_AGG]
		, st.[LIMIT_DISCPROD_IND]
		, st.[LIMIT_DISCPROD_AGG]
		, st.[LIMIT_LOSTEARNINGS_IND]
		, st.[LIMIT_LOSTEARNINGS_AGG]
		, st.[LIMIT_MEDICALPAYMENTS]
		, st.[DED_PL_IND]
		, st.[DED_PL_AGG]
		, st.[DED_GL_IND]
		, st.[DED_GL_AGG]
		, st.[DED_EBL_IND]
		, st.[DED_EBL_AGG]
		, st.[DED_SM_IND]
		, st.[DED_SM_AGG]
		, st.[DED_EPL_IND]
		, st.[DED_EPL_AGG]
		, st.[DED_DISCPROD]
		, st.[RETRODATE_PL]
		, st.[RETRODATE_GL]
		, st.[RETRODATE_EBL]
		, st.[RETRODATE_SM]
		, st.[RETRODATE_EPL]
		, st.[BED_EQUIVALENTS]
		, st.[EXPERIENCE_RATING_FACTOR]
		, st.[MANUAL_PREMIUM]
		, st.[EPL_PREMIUM]
		, st.[SCHEDULE_CREDIT_DEBIT]
		, st.[RECEIPTS]
		, st.[VISITS]
		, st.[BEDS]
		, st.[TRANSPORTS]
		, st.[DONATIONS]
		, st.[STAFF]
		, st.[FULL_TIME_EMPLOYEES]
		, st.[PART_TIME_EMPLOYEES]
		, st.[ERP_PERIOD]
		, st.[ERP_PCT]
		, st.[LIMIT_LOSTEARNINGS_PER_OTHER]
		, st.[LIMIT_LOSTEARNINGS_PER_AGG]
		, st.[LIMIT_LOSTEARNINGS_PER_DOC]
		, st.[LIMIT_OTHER_IND]
		, st.[LIMIT_OTHER_AGG]
		, st.[LIMIT_UMB_ATT]
		, st.[RETAINED_AMOUNT]
		, st.[LIMIT_BUF_IND]
		, st.[LIMIT_BUF_AGG]
		, st.[PRIMARY_EXCESS_UMBRELLA]
		, st.[LIMIT_EXCESS_IND]
		, st.[LIMIT_EXCESS_AGG]
		, st.[EXCESS_ATT_PT]
		, st.[EXCESS_UNDER_RET]
		, st.[LIMIT_PRIV_PAT_CLAIM]
		, st.[RET_PRIV_PAT_CLAIM]
		, st.[DED_PROP_DAMAGE]
		FROM  [AW_SRC].[darwin].[DW_POLICY_MMMF] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.MMMF_SUBID
			AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MMMF] y
						WHERE st.MMMF_SUBID = y.MMMF_SUBID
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
     
