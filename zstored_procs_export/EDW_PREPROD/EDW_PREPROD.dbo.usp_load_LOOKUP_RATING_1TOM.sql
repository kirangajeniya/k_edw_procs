-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_1TOM

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_1TOM]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_1TOM
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_1TOM Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_1TOM];           	
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_1TOM]
			   ([PLCY_NBR]
			   ,[SUBID]
			   ,[POLICY_QUOTE_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TIMESTAMP]
			   ,[TYPE]
			   ,[NUMBER1]
			   ,[NUMBER2]
			   ,[NUMBER3]
			   ,[TEXT1]
			   ,[TEXT2]
			   ,[TEXT3]
			   ,[DATE1]
			   ,[DATE2]
			   ,[DATE3]
			   ,[DATE4]
			   ,[TEXT4]
			   ,[NUMBER4]
			   ,[DATE5]
			   ,[TEXT5]
			   ,[NUMBER5]
			   ,[DATE6]
			   ,[TEXT6]
			   ,[NUMBER6]
			   ,[DATE7]
			   ,[TEXT7]
			   ,[NUMBER7]
			   ,[DATE8]
			   ,[TEXT8]
			   ,[NUMBER8]
			   ,[DATE9]
			   ,[TEXT9]
			   ,[NUMBER9]
			   ,[DATE10]
			   ,[TEXT10]
			   ,[NUMBER10])		
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR		       
			, st.[SUBID]
			, st.[POLICY_QUOTE_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[DRAGON_OBJECT_ID]
			, st.[TIMESTAMP]
			, st.[TYPE]
			, st.[NUMBER1]
			, st.[NUMBER2]
			, st.[NUMBER3]
			, st.[TEXT1]
			, st.[TEXT2]
			, st.[TEXT3]
			, st.[DATE1]
			, st.[DATE2]
			, st.[DATE3]
			, st.[DATE4]
			, st.[TEXT4]
			, st.[NUMBER4]
			, st.[DATE5]
			, st.[TEXT5]
			, st.[NUMBER5]
			, st.[DATE6]
			, st.[TEXT6]
			, st.[NUMBER6]
			, st.[DATE7]
			, st.[TEXT7]
			, st.[NUMBER7]
			, st.[DATE8]
			, st.[TEXT8]
			, st.[NUMBER8]
			, st.[DATE9]
			, st.[TEXT9]
			, st.[NUMBER9]
			, st.[DATE10]
			, st.[TEXT10]
			, st.[NUMBER10]

		  FROM [AW_SRC].[darwin].[DW_RATING_1TOM] as st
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

