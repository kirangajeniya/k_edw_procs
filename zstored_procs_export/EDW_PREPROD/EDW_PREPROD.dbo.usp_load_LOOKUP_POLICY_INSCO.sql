-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_INSCO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_INSCO
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_INSCO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_INSCO Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/26/2015	Edwin I		 Initial version.  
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

				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_INSCO];
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_INSCO]
				   (
						[PLCY_NBR]
					   ,[SUBID]
					   ,[DRAGON_OBJECT_ID]
					   ,[TRANSACTION_ID]
					   ,[USER_SESSION_ID]
					   ,[TIMESTAMP]
					   ,[INSCO_DO_LIMIT]
					   ,[INSCO_EO_LIMIT]
					   ,[INSCO_EPL_LIMIT]
					   ,[INSCO_AGG_LIMIT]
					   ,[INSCO_DO_RET_INSPERSONS]
					   ,[INSCO_DO_RET_COMPANY]
					   ,[INSCO_EO_RET]
					   ,[INSCO_EO_RET_EXTRA_CONTRACTUAL]
					   ,[INSCO_EPL_RET]
					   ,[TOTAL_ASSETS]
					   ,[TOTAL_REVENUES]
					   ,[NUMBER_OF_EMPLOYEES]
					   ,[GROSS_WRITTEN_PREMIUM]
					   ,[DO_PURCHASED]
					   ,[EO_PURCHASED]
					   ,[EPL_PURCHASED]
					   ,[P_AND_P_LIT_DATE]
					   ,[P_AND_P_NOT_APPLICABLE]
					   ,[DO_PREMIUM]
					   ,[EO_PREMIUM]
					   ,[EPL_PREMIUM]
					   ,[PRO_DO_INCLUDED]
					   ,[PRO_EO_INCLUDED]
					   ,[PRO_EPL_INCLUDED]
					   ,[PRO_PRIVACY_UPSELL_INCLUDED]
					   ,[PRO_DO_AGG_LIMIT]
					   ,[PRO_DO_MGMT_LIABILITY_LIMIT]
					   ,[PRO_DO_DERIV_COSTS_LIMIT]
					   ,[PRO_RETENTION1_DO]
					   ,[PRO_RETENTION2_DO]
					   ,[PRO_DO_PREMIUM]
					   ,[PRO_DO_RETRO_DATE]
					   ,[PRO_DO_PP_LIT_DATE]
					   ,[PRO_EPL_AGG_LIMIT]
					   ,[PRO_EPL_EMPLOYMENT_PRACTICES]
					   ,[PRO_EPL_THIRD_PARTY_LIMIT]
					   ,[PRO_RETENTION_EPL]
					   ,[PRO_EPL_PREMIUM]
					   ,[PRO_EPL_RETRO_DATE]
					   ,[PRO_EPL_PP_LIT_DATE]
					   ,[PRO_EO_AGG_LIMIT]
					   ,[PRO_EO_LIMIT]
					   ,[PRO_EO_GOV_CLAIM_LIMIT]
					   ,[PRO_RETENTION1_EO]
					   ,[PRO_RETENTION2_EO]
					   ,[PRO_EO_PREMIUM]
					   ,[PRO_EO_RETRO_DATE]
					   ,[PRO_EO_PP_LIT_DATE]
					   ,[PRO_PRIVACY_NETSEC1]
					   ,[PRO_PRIVACY_NETSEC2]
					   ,[PRO_NO_OF_INDIVIDUALS]
					   ,[PRO_PRIVACY_FIRST_PARTY]
					   ,[PRO_BRS_RATE_CAP_PCT]
					   ,[PRO_BRS_IMPLIED_LIMIT]
					   ,[PRO_PRIVACY_LIMIT_PER_CLAIM]
					   ,[PRO_PRIVACY_AGG_LIMIT]
					   ,[PRO_PRIVACY_RETENTION1]
					   ,[PRO_PRIVACY_RETENTION2]
					   ,[PRO_PRIVACY_LIABILITY_PREMIUM]
					   ,[PRO_FIRST_PARTY_PREMIUM]
					   ,[PRO_LIABILITY_PREMIUM]
					   ,[PRO_POLICY_AGGREGATE]
					   ,[PRO_LIMIT_SHARING1]
					   ,[PRO_LIMIT_SHARING2]
					   ,[PRO_ERP1_MONTHS]
					   ,[PRO_ERP1_PCT_PREM]
					   ,[PRO_ERP2_MONTHS]
					   ,[PRO_ERP2_PCT_PREM]
					   ,[PRO_ERP3_MONTHS]
					   ,[PRO_ERP3_PCT_PREM]
					   ,[PRO_POLICY_SHARE]
					   ,[PRO_PART_OF_LAYER]
					)
  				SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
					  , st.[INSCO_SUBID] AS SUBID
					  , st.[DRAGON_OBJECT_ID]
					  , st.[TRANSACTION_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TIMESTAMP]
					  , st.[INSCO_DO_LIMIT]
					  , st.[INSCO_EO_LIMIT]
					  , st.[INSCO_EPL_LIMIT]
					  , st.[INSCO_AGG_LIMIT]
					  , st.[INSCO_DO_RET_INSPERSONS]
					  , st.[INSCO_DO_RET_COMPANY]
					  , st.[INSCO_EO_RET]
					  , st.[INSCO_EO_RET_EXTRA_CONTRACTUAL]
					  , st.[INSCO_EPL_RET]
					  , st.[TOTAL_ASSETS]
					  , st.[TOTAL_REVENUES]
					  , st.[NUMBER_OF_EMPLOYEES]
					  , st.[GROSS_WRITTEN_PREMIUM]
					  , st.[DO_PURCHASED]
					  , st.[EO_PURCHASED]
					  , st.[EPL_PURCHASED]
					  , st.[P_AND_P_LIT_DATE]
					  , st.[P_AND_P_NOT_APPLICABLE]
					  , st.[DO_PREMIUM]
					  , st.[EO_PREMIUM]
					  , st.[EPL_PREMIUM]
					  , st.[PRO_DO_INCLUDED]
					  , st.[PRO_EO_INCLUDED]
					  , st.[PRO_EPL_INCLUDED]
					  , st.[PRO_PRIVACY_UPSELL_INCLUDED]
					  , st.[PRO_DO_AGG_LIMIT]
					  , st.[PRO_DO_MGMT_LIABILITY_LIMIT]
					  , st.[PRO_DO_DERIV_COSTS_LIMIT]
					  , st.[PRO_RETENTION1_DO]
					  , st.[PRO_RETENTION2_DO]
					  , st.[PRO_DO_PREMIUM]
					  , st.[PRO_DO_RETRO_DATE]
					  , st.[PRO_DO_PP_LIT_DATE]
					  , st.[PRO_EPL_AGG_LIMIT]
					  , st.[PRO_EPL_EMPLOYMENT_PRACTICES]
					  , st.[PRO_EPL_THIRD_PARTY_LIMIT]
					  , st.[PRO_RETENTION_EPL]
					  , st.[PRO_EPL_PREMIUM]
					  , st.[PRO_EPL_RETRO_DATE]
					  , st.[PRO_EPL_PP_LIT_DATE]
					  , st.[PRO_EO_AGG_LIMIT]
					  , st.[PRO_EO_LIMIT]
					  , st.[PRO_EO_GOV_CLAIM_LIMIT]
					  , st.[PRO_RETENTION1_EO]
					  , st.[PRO_RETENTION2_EO]
					  , st.[PRO_EO_PREMIUM]
					  , st.[PRO_EO_RETRO_DATE]
					  , st.[PRO_EO_PP_LIT_DATE]
					  , st.[PRO_PRIVACY_NETSEC1]
					  , st.[PRO_PRIVACY_NETSEC2]
					  , st.[PRO_NO_OF_INDIVIDUALS]
					  , st.[PRO_PRIVACY_FIRST_PARTY]
					  , st.[PRO_BRS_RATE_CAP_PCT]
					  , st.[PRO_BRS_IMPLIED_LIMIT]
					  , st.[PRO_PRIVACY_LIMIT_PER_CLAIM]
					  , st.[PRO_PRIVACY_AGG_LIMIT]
					  , st.[PRO_PRIVACY_RETENTION1]
					  , st.[PRO_PRIVACY_RETENTION2]
					  , st.[PRO_PRIVACY_LIABILITY_PREMIUM]
					  , st.[PRO_FIRST_PARTY_PREMIUM]
					  , st.[PRO_LIABILITY_PREMIUM]
					  , st.[PRO_POLICY_AGGREGATE]
					  , st.[PRO_LIMIT_SHARING1]
					  , st.[PRO_LIMIT_SHARING2]
					  , st.[PRO_ERP1_MONTHS]
					  , st.[PRO_ERP1_PCT_PREM]
					  , st.[PRO_ERP2_MONTHS]
					  , st.[PRO_ERP2_PCT_PREM]
					  , st.[PRO_ERP3_MONTHS]
					  , st.[PRO_ERP3_PCT_PREM]
					  , st.[PRO_POLICY_SHARE]
					  , st.[PRO_PART_OF_LAYER]

					 FROM [AW_SRC].[darwin].[DW_POLICY_INSCO] as st
  						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.INSCO_SUBID
							AND att_plcy.END_DATE = '12/31/9999'

					WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_INSCO y
										WHERE st.INSCO_SUBID = y.INSCO_SUBID
										)
								AND att_plcy.PLCY_NBR IS NOT NULL  ;
			


 
			
                             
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
     
