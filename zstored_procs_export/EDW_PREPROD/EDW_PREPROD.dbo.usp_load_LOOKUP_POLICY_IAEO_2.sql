-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IAEO_2

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IAEO_2
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_IAEO_2
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IAEO_2 Table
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

				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IAEO_2];
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IAEO_2] 
					(
						[PLCY_NBR]
						,[SUBID]
						,[DRAGON_OBJECT_ID]
						,[USER_SESSION_ID]
						,[TRANSACTION_ID]
						,[TIMESTAMP]
						,[NUMBER_OF_CLAIMS]
						,[PCT_BUSINESS_PLACED_RETAIL]
						,[PCT_BUSINESS_PLACED_WHOLESALE]
						,[PCT_BUSINESS_PLACED_MGA_GA]
						,[PCT_BUSINESS_PLACED_OTHER]
						,[PERSONAL_PERSONAL_AUTO_PCT]
						,[OTHER_LIFE_ACC_HEALTH_GRP_PCT]
						,[EXPIRING_EO_CARRIER_NAME]
						,[EXPIRING_EO_PREMIUM]
						,[EXPIRING_EO_LIMIT]
						,[EXPIRING_EO_DEDUCTABLE]
						,[EXPIRING_EO_RETRO_DATE]
						,[EXPRIING_EO_FULL_RETRO_COVER]
						,[EXPIRING_EO_EXPIRATION_DATE]
						,[EXPIRING_EO_NONBUYER]
						,[TOTAL_REVENUE]
						,[NUMBER_OF_EMPLOYEES]
						,[DATE_OF_ESTABLISHMENT]
						,[OWNERS_NAME]
						,[OWNER_YEARS_EXPERIENCE]
						,[ALL_INSURERS_RATED_A_APPROVED]
						,[INVESTIGATION_BY_REG_AGENCY]
						,[LICENSE_REVOKED_SUSPENDED]
						,[EO_POLICY_DECLINE_NONREW]
						,[AWARE_CLAIM_MAY_ARISE]
						,[RATE_MOD_STAFF_PREMIUM_VOLUME]
						,[RATE_MODPRIOR_CLAIMS_HISTORY]
						,[RATE_MOD_ADMITTED_NONADMITTED]
						,[RATE_MOD_QUALITY_SELF_AUDIT]
						,[RATE_MOD_INSURERS_A_RATED]
						,[RATE_MOD_UNUSUAL_RISK]
						,[CURRENT_RETRO_DATE]
						,[CURRENT_FULL_RETRO_COVERAGE]
						,[INVESTIGATE_REG_AGENCY_EXPLAIN]
						,[LICENSE_REVOKE_SUSPEND_EXPLAIN]
						,[EO_POLICY_DECL_NONREW_EXPLAIN]
						,[AWARE_CLAIM_MAY_ARISE_EXPLAIN]
						,[CLAIM_BEEN_MADE]
						,[CLAIM_BEEN_MADE_EXPLAIN]
				)
				SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[IAEO_SUBID] AS SUBID
						, st.[DRAGON_OBJECT_ID]
						, st.[USER_SESSION_ID]
						, st.[TRANSACTION_ID]
						, st.[TIMESTAMP]
						, st.[NUMBER_OF_CLAIMS]
						, st.[PCT_BUSINESS_PLACED_RETAIL]
						, st.[PCT_BUSINESS_PLACED_WHOLESALE]
						, st.[PCT_BUSINESS_PLACED_MGA_GA]
						, st.[PCT_BUSINESS_PLACED_OTHER]
						, st.[PERSONAL_PERSONAL_AUTO_PCT]
						, st.[OTHER_LIFE_ACC_HEALTH_GRP_PCT]
						, st.[EXPIRING_EO_CARRIER_NAME]
						, st.[EXPIRING_EO_PREMIUM]
						, st.[EXPIRING_EO_LIMIT]
						, st.[EXPIRING_EO_DEDUCTABLE]
						, st.[EXPIRING_EO_RETRO_DATE]
						, st.[EXPRIING_EO_FULL_RETRO_COVER]
						, st.[EXPIRING_EO_EXPIRATION_DATE]
						, st.[EXPIRING_EO_NONBUYER]
						, st.[TOTAL_REVENUE]
						, st.[NUMBER_OF_EMPLOYEES]
						, st.[DATE_OF_ESTABLISHMENT]
						, st.[OWNERS_NAME]
						, st.[OWNER_YEARS_EXPERIENCE]
						, st.[ALL_INSURERS_RATED_A_APPROVED]
						, st.[INVESTIGATION_BY_REG_AGENCY]
						, st.[LICENSE_REVOKED_SUSPENDED]
						, st.[EO_POLICY_DECLINE_NONREW]
						, st.[AWARE_CLAIM_MAY_ARISE]
						, st.[RATE_MOD_STAFF_PREMIUM_VOLUME]
						, st.[RATE_MODPRIOR_CLAIMS_HISTORY]
						, st.[RATE_MOD_ADMITTED_NONADMITTED]
						, st.[RATE_MOD_QUALITY_SELF_AUDIT]
						, st.[RATE_MOD_INSURERS_A_RATED]
						, st.[RATE_MOD_UNUSUAL_RISK]
						, st.[CURRENT_RETRO_DATE]
						, st.[CURRENT_FULL_RETRO_COVERAGE]
						, st.[INVESTIGATE_REG_AGENCY_EXPLAIN]
						, st.[LICENSE_REVOKE_SUSPEND_EXPLAIN]
						, st.[EO_POLICY_DECL_NONREW_EXPLAIN]
						, st.[AWARE_CLAIM_MAY_ARISE_EXPLAIN]
						, st.[CLAIM_BEEN_MADE]
						, st.[CLAIM_BEEN_MADE_EXPLAIN]

				FROM [AW_SRC].[darwin].[DW_POLICY_IAEO_2] as st
    						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.IAEO_SUBID
							AND att_plcy.END_DATE = '12/31/9999'
	
				WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_IAEO_2 y
										WHERE st.IAEO_SUBID = y.IAEO_SUBID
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
     
