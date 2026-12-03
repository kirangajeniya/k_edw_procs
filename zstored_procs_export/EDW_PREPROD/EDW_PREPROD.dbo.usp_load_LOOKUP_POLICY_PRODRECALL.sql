-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_PRODRECALL

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_PRODRECALL
     AS
     
/************************************************************************************************************************************

**		Name:	EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_PRODRECALL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_PRODRECALL Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		11/03/2015	 Edwin I		 Initial version.  
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.

**		08/31/2016	 Edwin I	 New Columns were added to this Lookup and Souce table selection list.
	       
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_PRODRECALL];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_PRODRECALL]      
		    (
			   [PLCY_NBR]
			  ,[SUBID]
			  ,[DRAGON_OBJECT_ID]
			  ,[TRANSACTION_ID]
			  ,[USER_SESSION_ID]
			  ,[TIMESTAMP]
			  ,[PR_PUB_PRI_DESIGNATION]
			  ,[PR_BRANCH]
			  ,[PR_GROSS_REVENUE]
			  ,[PR_DB_NUMBER]
			  ,[PR_POLICY_ACCOUNT_LEGAL_NAME]
			  ,[PR_REINS_DESIGNATION]
			  ,[PR_PRODUCER_COMM]
			  ,[PR_TYPE_OF_BUSINESS]
			  ,[PR_HEADQUARTER_STATE]
			  ,[PR_ACI_LMT]
			  ,[PR_ACI_AGGR_LMT]
			  ,[PR_MPT_LMT]
			  ,[PR_MPT_AGGR_LMT]
			  ,[PR_PE_LMT]
			  ,[PR_PE_AGGR_LMT]
			  ,[PR_IRF_EACH_INC]
			  ,[PR_IRF_AGGR_LMT]
			  ,[PR_POLICY_AGGR]
			  ,[PR_ACL]
			  ,[PR_MPT]
			  ,[PR_PE]
			  ,[PR_3PARTY_PR_LIAB]
			  ,[PR_RE_SUB_LMT]
			  ,[PR_ADV_PUB_SUB_LMT]
			  ,[PR_GOV_SUB_LMT]
			  ,[PR_ACI_PREM]
			  ,[PR_MPT_PREM]
			  ,[PR_3PARTY_PR_PREM]
			  ,[PR_GOV_PREM]
			  ,[PR_ADV_PUB_PREM]
			  ,[PR_TOT_PREM]
			  ,[PR_REFF_CONT_AWAC]
			  ,[PR_SPE_ACCPTANCE_CONT]
			  ,[PR_REFF_CONT_AWAC_DT]
			  ,[PR_SPE_ACCPTANCE_CONT_DT]
			  ,[PR_MIN_EARN_PREM_PER]
			  ,[PR_TRIA_ACPT_REJT]
			  ,[PR_TRIA_AMT]
			  ,[PR_HZD_ACI]
			  ,[PR_HZD_MPT]
			  ,[PR_HZD_3PARTY]
			  ,[PR_DESIGN_INC_CONST]
			  ,[PR_PRE_INCIDENT_FEE]

			  --Newly added columns 31/08/2016

				,[PR_HZD_1STPARTY]
				,[PR_1STPARTY_PR_PREM]
				,[LIMIT_1STPARTY_OCCUR]
				,[LIMIT_1STPARTY_AGG]
				,[LIMIT_3RDPARTY_OCCUR]
				,[LIMIT_3RDPARTY_AGG]
				,[LIMITINFO_POLICY_AGG]
				,[RET_1STPARTY]
				,[RET_3RDPARTY]
				,[LOL_BASED_ON_UL]
				,[EXCESS_TOT_BASED_ON_UL])
 
		SELECT
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[SUBID]
			, st.[DRAGON_OBJECT_ID]
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[TIMESTAMP]
			, st.[PR_PUB_PRI_DESIGNATION]
			, st.[PR_BRANCH]
			, st.[PR_GROSS_REVENUE]
			, st.[PR_DB_NUMBER]
			, st.[PR_POLICY_ACCOUNT_LEGAL_NAME]
			, st.[PR_REINS_DESIGNATION]
			, st.[PR_PRODUCER_COMM]
			, st.[PR_TYPE_OF_BUSINESS]
			, st.[PR_HEADQUARTER_STATE]
			, st.[PR_ACI_LMT]
			, st.[PR_ACI_AGGR_LMT]
			, st.[PR_MPT_LMT]
			, st.[PR_MPT_AGGR_LMT]
			, st.[PR_PE_LMT]
			, st.[PR_PE_AGGR_LMT]
			, st.[PR_IRF_EACH_INC]
			, st.[PR_IRF_AGGR_LMT]
			, st.[PR_POLICY_AGGR]
			, st.[PR_ACL]
			, st.[PR_MPT]
			, st.[PR_PE]
			, st.[PR_3PARTY_PR_LIAB]
			, st.[PR_RE_SUB_LMT]
			, st.[PR_ADV_PUB_SUB_LMT]
			, st.[PR_GOV_SUB_LMT]
			, st.[PR_ACI_PREM]
			, st.[PR_MPT_PREM]
			, st.[PR_3PARTY_PR_PREM]
			, st.[PR_GOV_PREM]
			, st.[PR_ADV_PUB_PREM]
			, st.[PR_TOT_PREM]
			, st.[PR_REFF_CONT_AWAC]
			, st.[PR_SPE_ACCPTANCE_CONT]
			, st.[PR_REFF_CONT_AWAC_DT]
			, st.[PR_SPE_ACCPTANCE_CONT_DT]
			, st.[PR_MIN_EARN_PREM_PER]
			, st.[PR_TRIA_ACPT_REJT]
			, st.[PR_TRIA_AMT]
			, st.[PR_HZD_ACI]
			, st.[PR_HZD_MPT]
			, st.[PR_HZD_3PARTY]
			, st.[PR_DESIGN_INC_CONST]
			, st.[PR_PRE_INCIDENT_FEE]
			, st.[PR_HZD_1STPARTY]

			-- Newly added 31/08/2016

			, st.[PR_1STPARTY_PR_PREM]
			, st.[LIMIT_1STPARTY_OCCUR]
			, st.[LIMIT_1STPARTY_AGG]
			, st.[LIMIT_3RDPARTY_OCCUR]
			, st.[LIMIT_3RDPARTY_AGG]
			, st.[LIMITINFO_POLICY_AGG]
			, st.[RET_1STPARTY]
			, st.[RET_3RDPARTY]
			, st.[LOL_BASED_ON_UL]
			, st.[EXCESS_TOT_BASED_ON_UL]
		
		 FROM [AW_SRC].[darwin].[DW_POLICY_PRODRECALL] as st 
		
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
					FROM  [AW_SRC].[darwin].[DW_POLICY_PRODRECALL] y
					WHERE st.SUBID = y.SUBID 
				) AND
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
     
