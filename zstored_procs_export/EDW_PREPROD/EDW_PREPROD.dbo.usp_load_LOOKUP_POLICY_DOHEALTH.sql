-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_DOHEALTH

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_DOHEALTH
     AS
     
      /***************************************************************************************************
     	**		Name:	dbo.usp_load_LOOKUP_POLICY_DOHEALTH
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_DOHEALTH.
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		06/23/2015	Edwin I		 Initial version.  Separated each table load out of
     	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
     	**                                   		into individual stored procs in EDW_PREPROD.
      
     *************************************************************************************************************/
     	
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DOHEALTH];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DOHEALTH]
			(
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[DOHC_MAX_AGG_LMT_OF_LIAB]
			   ,[DOHC_RET_INS_AGREEMENT_A]
			   ,[DOHC_RET_INS_AGREEMENT_B1]
			   ,[DOHC_RET_INS_AGREEMENT_B2]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[DOHC_PER_CLAIM_LMT_OF_LIAB]
			   ,[TOTAL_ASSETS]
			   ,[TOTAL_REVENUES]
			   ,[EQUITY]
			   ,[FULL_TIME_EMPLOYEES]
			   ,[PART_TIME_EMPLOYEES]
			   ,[ERP_PERIOD]
			   ,[ERP_PERCENTAGE]
			   ,[INSURING_AGREEMENT_A]
			   ,[INSURING_AGREEMENT_B1]
			   ,[INSURING_AGREEMENT_B2]
			   ,[ERP_PERIOD_MONTHS]
			   ,[ERP_PCT]
			   ,[ERP_PERIOD_MONTHS_2]
			   ,[ERP_PCT_2]
			   ,[ERP_PERIOD_MONTHS_3]
			   ,[ERP_PCT_3]
			)
		 SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR 
		      , st.[DOHEALTH_SUBID] AS SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[DOHC_MAX_AGG_LMT_OF_LIAB]
		      , st.[DOHC_RET_INS_AGREEMENT_A]
		      , st.[DOHC_RET_INS_AGREEMENT_B1]
		      , st.[DOHC_RET_INS_AGREEMENT_B2]
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[DOHC_PER_CLAIM_LMT_OF_LIAB]
		      , st.[TOTAL_ASSETS]
		      , st.[TOTAL_REVENUES]
		      , st.[EQUITY]
		      , st.[FULL_TIME_EMPLOYEES]
		      , st.[PART_TIME_EMPLOYEES]
		      , st.[ERP_PERIOD]
		      , st.[ERP_PERCENTAGE]
		      , st.[INSURING_AGREEMENT_A]
		      , st.[INSURING_AGREEMENT_B1]
		      , st.[INSURING_AGREEMENT_B2]
		      , st.[ERP_PERIOD_MONTHS]
		      , st.[ERP_PCT]
		      , st.[ERP_PERIOD_MONTHS_2]
		      , st.[ERP_PCT_2]
		      , st.[ERP_PERIOD_MONTHS_3]
		      , st.[ERP_PCT_3]

		  FROM [AW_SRC].[darwin].[DW_POLICY_DOHEALTH] AS st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[DOHEALTH_SUBID]
				AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_DOHEALTH] y
									WHERE st.DOHEALTH_SUBID = y.DOHEALTH_SUBID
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
     
