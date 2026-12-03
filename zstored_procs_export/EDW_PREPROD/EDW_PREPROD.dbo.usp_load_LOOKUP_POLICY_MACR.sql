-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MACR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MACR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MACR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MACR Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MACR];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MACR]
		     (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[ASSOC_MA_TRANSACTION]
			   ,[CLAIMS_OCC]
			   ,[TRANSACTION_VALUE]
			   ,[TRANSACTION_STRUCTURE]
			   ,[TRANSACTION_STRUCTURE_OTHER]
			   ,[LINE_OF_BUS]
			   ,[LINE_OF_BUS_OTHER]
			   ,[LOSS_MITIGATION]
			   ,[LIMIT_OF_LIABILITY]
			   ,[RETENTION]
			   ,[DILIGENCE_FEE]
			   ,[TAXES]
			   ,[RETENTION_TEXT]
			   ,[TARGET]
			   ,[UND_LMITS_PURCHASED]
			   ,[TRANSACTION_GEOGRAPHY]
			   ,[TYPE_OF_EXPOSURE]
			   ,[TARGET_TYPE_OF_ORG]
			   ,[BUYER_TYPE_OF_ORG]
			   ,[SELLER_TYPE_OF_ORG]
			   ,[BUYER_MARKET_CAP]
			   ,[SELLER_MARKET_CAP]
			   ,[TARGET_MARKET_CAP]
			   ,[BUYER_TOT_ASSETS]
			   ,[SELLER_TOT_ASSETS]
			   ,[TARGET_TOT_ASSETS]
			   ,[BUYER_TOT_REV]
			   ,[SELLER_TOT_REV]
			   ,[TARGET_TOT_REV]
			   ,[EXP_VAL]
			   ,[TRAN_GEO_COMMENTS]
			   ,[ERP_MA]
			   ,[ERP_PERC_OF_PREM]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[SUBID]
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[ASSOC_MA_TRANSACTION]
		      , st.[CLAIMS_OCC]
		      , st.[TRANSACTION_VALUE]
		      , st.[TRANSACTION_STRUCTURE]
		      , st.[TRANSACTION_STRUCTURE_OTHER]
		      , st.[LINE_OF_BUS]
		      , st.[LINE_OF_BUS_OTHER]
		      , st.[LOSS_MITIGATION]
		      , st.[LIMIT_OF_LIABILITY]
		      , st.[RETENTION]
		      , st.[DILIGENCE_FEE]
		      , st.[TAXES]
		      , st.[RETENTION_TEXT]
		      , st.[TARGET]
		      , st.[UND_LMITS_PURCHASED]
		      , st.[TRANSACTION_GEOGRAPHY]
		      , st.[TYPE_OF_EXPOSURE]
		      , st.[TARGET_TYPE_OF_ORG]
		      , st.[BUYER_TYPE_OF_ORG]
		      , st.[SELLER_TYPE_OF_ORG]
		      , st.[BUYER_MARKET_CAP]
		      , st.[SELLER_MARKET_CAP]
		      , st.[TARGET_MARKET_CAP]
		      , st.[BUYER_TOT_ASSETS]
		      , st.[SELLER_TOT_ASSETS]
		      , st.[TARGET_TOT_ASSETS]
		      , st.[BUYER_TOT_REV]
		      , st.[SELLER_TOT_REV]
		      , st.[TARGET_TOT_REV]
		      , st.[EXP_VAL]
		      , st.[TRAN_GEO_COMMENTS]
		      , st.[ERP_MA]
		      , st.[ERP_PERC_OF_PREM]

		FROM [AW_SRC].[darwin].[DW_POLICY_MACR] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
					FROM  [AW_SRC].[darwin].[DW_POLICY_MACR] y
					WHERE st.SUBID = y.SUBID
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
     
