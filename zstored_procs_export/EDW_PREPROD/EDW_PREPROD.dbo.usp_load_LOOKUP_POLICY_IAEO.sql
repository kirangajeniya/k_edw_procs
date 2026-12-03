-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IAEO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IAEO
     AS
     
/************************************************************************************************************************************

**		Name:	EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_IAEO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IAEO Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/26/2015	Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
**	    10/05/2015	Edwin I.	30 new columns added to
      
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

				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IAEO];
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IAEO]
      		 SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR 
				, st.[IAEO_SUBID] AS SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[IAEO_AGG_LMT_OF_LIAB_AB]
				, st.[IAEO_AGG_LMT_OF_LIAB_C]
				, st.[IAEO_DED_EACH_CLAIM]
				, st.[IAEO_IND_LMT_OF_LIAB_AB]     
				, st.[TRANSACTION_ID]
				, st.[USER_SESSION_ID]
				, st.[TIMESTAMP]
				, st.[IAEO_EACHCLAIM_LMT_OF_LIAB_A]
				, st.[IAEO_AGG_LMT_OF_LIAB_A]
				, st.[IAEO_LMT_OF_LIAB_B]
				, st.[IAEO_AGG_LMT_OF_LIAB_ALL]
				, st.[IAEO_RETENTION_EACH_CLAIM_A]
				, st.[TOTAL_AGENCY_PREMIUMS]
				, st.[HAZARD_GROUP_A_PREMIUM]
				, st.[HAZARD_GROUP_B_PREMIUM]
				, st.[HAZARD_GROUP_C_PREMIUM]
				, st.[HAZARD_GROUP_A_PREMIUM_PCT]
				, st.[HAZARD_GROUP_B_PREMIUM_PCT]
				, st.[HAZARD_GROUP_C_PREMIUM_PCT]
				, st.[COMM_AUTO_NON_STANDARD]
				, st.[COMM_AUTO_STANDARD]
				, st.[COMM_AVIATION]
				, st.[COMM_BONDS_SURETY]
				, st.[COMM_CGL_BOP]
				, st.[COMM_CROP_COVERAGES]
				, st.[COMM_INLAND_MARINE]
				, st.[COMM_LIVESTOCK_MORTALITY]
				, st.[COMM_LONG_HAUL_TRUCKING]
				, st.[COMM_MEDICAL_MALPRACTICE]
				, st.[COMM_OTHER]
				, st.[COMM_PRODUCT_LIABILITY]
				, st.[COMM_PROFESSIONAL_LIABILITY]
				, st.[COMM_SMP_CMP_PACKAGE]
				, st.[COMM_UMBRELLA_EXCESS]
				, st.[COMM_WET_MARINE]
				, st.[COMM_WORKERS_COMPENSATION]
				, st.[COMM_AUTO_NON_STANDARD_PCT]
				, st.[COMM_AUTO_STANDARD_PCT]
				, st.[COMM_AVIATION_PCT]
				, st.[COMM_BONDS_SURETY_PCT]
				, st.[COMM_CGL_BOP_PCT]
				, st.[COMM_CROP_COVERAGES_PCT]
				, st.[COMM_INLAND_MARINE_PCT]
				, st.[COMM_LIVESTOCK_MORTAL_PCT]
				, st.[COMM_LONG_HAUL_TRUCK_PCT]
				, st.[COMM_MED_MALPRACTICE_PCT]
				, st.[COMM_OTHER_PCT]
				, st.[COMM_PRODUCT_LIABILITY_PCT]
				, st.[COMM_PROF_LIABILITY_PCT]
				, st.[COMM_SMP_CMP_PACKAGE_PCT]
				, st.[COMM_UMBRELLA_EXCESS_PCT]
				, st.[COMM_WET_MARINE_PCT]
				, st.[COMM_WORKERS_COMP_PCT]
				, st.[PERSONAL_AUTO_NON_STANDARD]
				, st.[PERSONAL_AUTO_STANDARD]
				, st.[PERSONAL_HOMEOWNERS]
				, st.[PERSONAL_MOBILE_HOME_RV]
				, st.[PERSONAL_MOTORCYCLE]
				, st.[PERSONAL_NONSTANDARD_FIRE]
				, st.[PERSONAL_OTHER]
				, st.[PERSONAL_PLEASURE_BOATS]
				, st.[PERSONAL_UMBRELLA_EXCESS]
				, st.[PERSONAL_WIND_FLOOD_EQ]
				, st.[PERSONAL_AUTO_NON_STANDARD_PCT]
				, st.[PERSONAL_AUTO_STANDARD_PCT]
				, st.[PERSONAL_HOMEOWNERS_PCT]
				, st.[PERSONAL_MOBILE_HOME_RV_PCT]
				, st.[PERSONAL_MOTORCYCLE_PCT]
				, st.[PERSONAL_NONSTANDARD_FIRE_PCT]
				, st.[PERSONAL_OTHER_PCT]
				, st.[PERSONAL_PLEASURE_BOATS_PCT]
				, st.[PERSONAL_UMBRELLA_EXCESS_PCT]
				, st.[PERSONAL_WIND_FLOOD_EQ_PCT]
				, st.[LIFE_A_AND_H_GROUP]
				, st.[LIFE_A_AND_H_INDIVIDUAL]
				, st.[LIFE_HMO_PPO_DSP]
				, st.[LIFE_LIFE_GROUP]
				, st.[LIFE_LIFE_INDIVIDUAL]
				, st.[LIFE_OTHER]
				, st.[LIFE_A_AND_H_GROUP_PCT]
				, st.[LIFE_A_AND_H_INDIVIDUAL_PCT]
				, st.[LIFE_HMO_PPO_DSP_PCT]
				, st.[LIFE_LIFE_GROUP_PCT]
				, st.[LIFE_LIFE_INDIVIDUAL_PCT]
				, st.[LIFE_OTHER_PCT]
				, st.[LIFE_ANNUITIES]
				, st.[LIFE_ANNUITIES_PCT]
				, st.[LMT_SUBPEONAS_C]
				, st.[LMT_BREACH_INDV]
				, st.[LMT_SUPP_PRIV]
				, st.[LMT_BREACH_IMPLIED]
				, st.[LMT_PRIV_PER_CLAIM]
				, st.[LMT_PRIV_AGG]
				, st.[RET_PER_CLAIM_A]
				, st.[RET_PRIV_D_AND_E]
				, st.[RET_PRIV_EO]
				, st.[DEFENSE_INSIDE_VS_OUTSIDE]
				, st.[DEFAULT_COMMISSION_PCT]
				, st.[PRODUCER_COMMISSION_PCT]
				, st.[AGGREGATE_RETENTION]
				, st.[MAINTENANCE_RETENTION]
				, st.[ERP_PCT_OF_PREM]
				, st.[ERP_PCT_OF_PREM_2]
				, st.[ERP_PCT_OF_PREM_3]
				, st.[BREACH_RATE_CAP_PCT]
				, st.[EO_LIAB_PREMIUM]
				, st.[PRIV_LIAB_PREM]
				, st.[PRIV_FIRST_PARTY_PREM]
				, st.[PUNITIVE_DAMAGES_EXCLUDED]
				, st.[LH_GROSS_REVENUE]
				, st.[PC_GROSS_REVENUE]
				, st.[OTHER_GROSS_REVENUE]
				, st.[PERSONALLY_IDENT_RECORDS]
				, st.[LAPTOPS_WHOLE_DISK_ENCRYPT]
				, st.[WIRELESS_NETWORK_PROTOCOL]
				, st.[BACKUPS_ON_TAPE]
				, st.[PAYMENT_CARD_INDUSTRY]

			  FROM [AW_SRC].[darwin].[DW_POLICY_IAEO] as st
  					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.IAEO_SUBID
						AND att_plcy.END_DATE = '12/31/9999'
	
				WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_IAEO y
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
     
