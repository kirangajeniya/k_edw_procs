-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_DW_QUOTE

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_DW_QUOTE
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_DW_QUOTE
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_QUOTE Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		09/03/2015	 Edwin I		 Initial version.  
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.
**		CDA		09/12/2019		add  Project_ID and Project_Address_ID
      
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
			

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_DW_QUOTE];

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_DW_QUOTE]
					   ([PLCY_NBR]
					   ,[SUBID]
					   ,[QUOTE_OBJECT_ID]
					   ,[LIMIT1]
					   ,[LIMIT2]
					   ,[LIMIT3]
					   ,[LIMIT4]
					   ,[LIMIT5]
					   ,[LIMIT6]
					   ,[LIMIT7]
					   ,[LIMIT8]
					   ,[LIMIT9]
					   ,[LIMIT10]
					   ,[DED1]
					   ,[DED2]
					   ,[DED3]
					   ,[DED4]
					   ,[DED5]
					   ,[DED6]
					   ,[DED7]
					   ,[DED8]
					   ,[DED9]
					   ,[DED10]
					   ,[PREMIUM]
					   ,[EXCESS_LIMIT1]
					   ,[EXCESS_LIMIT2]
					   ,[EXCESS_ATTACHMENT]
					   ,[DATE_CREATED]
					   ,[NAME]
					   ,[CARRIER_ID]
					   ,[PRODUCT]
					   ,[QUOTE_STATUS]
					   ,[COMPOSITE_SEARCH_KEY]
					   ,[PROJECT_ID]
      					   ,[PROJECT_ADDRESS_ID])
		   
			SELECT 
				  att_plcy.PLCY_NBR as PLCY_NBR
				  , st.[SUBID]
				  , st.[QUOTE_OBJECT_ID]
				  , st.[LIMIT1]
				  , st.[LIMIT2]
				  , st.[LIMIT3]
				  , st.[LIMIT4]
				  , st.[LIMIT5]
				  , st.[LIMIT6]
				  , st.[LIMIT7]
				  , st.[LIMIT8]
				  , st.[LIMIT9]
				  , st.[LIMIT10]
				  , st.[DED1]
				  , st.[DED2]
				  , st.[DED3]
				  , st.[DED4]
				  , st.[DED5]
				  , st.[DED6]
				  , st.[DED7]
				  , st.[DED8]
				  , st.[DED9]
				  , st.[DED10]
				  , st.[PREMIUM]
				  , st.[EXCESS_LIMIT1]
				  , st.[EXCESS_LIMIT2]
				  , st.[EXCESS_ATTACHMENT]
				  , st.[DATE_CREATED]
				  , st.[NAME]
				  , st.[CARRIER_ID]
				  , st.[PRODUCT]
				  , st.[QUOTE_STATUS]
				  , st.[COMPOSITE_SEARCH_KEY]
      				  , st.[PROJECT_ID]
      				  , st.[PROJECT_ADDRESS_ID]

			  FROM [AW_SRC].[darwin].[DW_QUOTE] AS st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
				AND att_plcy.END_DATE = '12/31/9999'
				and att_plcy.be_id like 'D%'

		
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
     
