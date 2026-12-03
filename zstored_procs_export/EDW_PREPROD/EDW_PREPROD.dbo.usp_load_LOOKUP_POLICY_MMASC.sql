-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMASC

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMASC
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMASC
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMASC Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMASC];
 
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMASC]
		   (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TIMESTAMP]
			   ,[PL_REQUESTED]
			   ,[EBL_REQUESTED]
			   ,[GL_REQUESTED]
			   ,[LIMIT_PL_PER_CLAIM]
			   ,[LIMIT_PL_AGGREGATE]
			   ,[LIMIT_EBL_PER_CLAIM]
			   ,[LIMIT_EBL_AGGREGATE]
			   ,[LIMIT_GL_PER_CLAIM]
			   ,[LIMIT_GL_AGGREGATE]
			   ,[LIMIT_POLICY_AGGREGATE]
			   ,[DED_PL]
			   ,[DED_EBL]
			   ,[DED_GL]
			   ,[DEFENSE]
			   ,[ERP_PERIOD]
			   ,[ERP_PCT]
			   ,[ALL_FACILITIES_SAME_LIMIT_DED]
			   ,[MANAGEMENT_COMPANY]
			   ,[OWNERSHIP_INTEREST_50]
			   ,[OWNERSHIP_INTEREST_15]
			   ,[MAXIMUM_PROCEDURES]
			   ,[EMPLOY_TYPE_HC_PROFESSIONALS]
			   ,[LICENSED_STATES_OPERATING]
			   ,[ANESTHESIA_CLASSA]
			   ,[ANESTHESIA_CLASSB]
			   ,[ANESTHESIA_CLASSC]
			   ,[CLAIMS_AGAINST_APPLICANT]
			   ,[CLAIMS_AWARE]
			   ,[ENV_OPERATING_ROOM_SIZE]
			   ,[ENV_WEEKLY_SPORE_TEST]
			   ,[ENV_MARK_STERILIZATION]
			   ,[ENV_STANDARD_DEFIB]
			   ,[ENV_MEDS_EMERGENCY_CART]
			   ,[ENV_NARCOTICS_SECURED]
			   ,[ENV_DATED_NARCOTIC_INV]
			   ,[ENV_MEDICATIONS_INVENTORIED]
			   ,[ENV_BLOOD_PROTOCOL]
			   ,[GEN_SFTY_WRITTEN_PERF_PLAN]
			   ,[GEN_SFTY_PEER_REVIEW]
			   ,[GEN_SFTY_CREDENTIALING]
			   ,[GEN_SFTY_PATIENT_BILL]
			   ,[GEN_SFTY_POST_ANESTHESIA_REC]
			   ,[GEN_SFTY_STABILITY_DISCHARGE]
			   ,[GEN_SFTY_NTL_PATIENT_SAFETY]
			   ,[ENV_AIRWAYS]
			   ,[ENV_STORE_AVAILABLE]
			   ,[ENV_FLUID_VOLUME]
			   ,[AC_DELIVERED_BY_QUALIFIED]
			   ,[AC_PHYSICIAN_PRE_SURGERY]
			   ,[AC_ASSESSED_CARDIAC_OXYGEN]
			   ,[AC_POST_CARE_AREA]
			   ,[AC_PROHIBIT_DRIVING]
			   ,[AC_LICENSED_24HR_STAYS]
			   ,[OE_CURRENT_HOSP_PRIV]
			   ,[OE_AGREEMENT_FAMOUS]
			   ,[OE_CHECK_EMPLOYEE_REFS]
			   ,[OE_LOCAL_EMERGENCY_TRANSPORT]
			   ,[OE_BASIC_LIFE_SUPPORT]
			   ,[OE_PRACTICE_PRIVILEGES]
			   ,[OE_PATIENT_SELECTION]
			   ,[OE_CONSENT_PROCESS]
			   ,[OE_ALCS_AVAILABLE]
			   ,[OE_POSTOP_INSTRUCTIONS]
			   ,[INS_COMP_CANCEL_NONRENEW]
			   ,[CANCEL_NONRENEW_REASON]
			   ,[CANCEL_NONRENEW_EXPLANATION]
			   ,[BED_EQUIVALENT]
			   ,[TOTAL_NUMBER_OF_PROCEDURES]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR 
		      , st.[MMASC_SUBID] as SUBID
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[DRAGON_OBJECT_ID]
		      , st.[TIMESTAMP]
		      , st.[PL_REQUESTED]
		      , st.[EBL_REQUESTED]
		      , st.[GL_REQUESTED]
		      , st.[LIMIT_PL_PER_CLAIM]
		      , st.[LIMIT_PL_AGGREGATE]
		      , st.[LIMIT_EBL_PER_CLAIM]
		      , st.[LIMIT_EBL_AGGREGATE]
		      , st.[LIMIT_GL_PER_CLAIM]
		      , st.[LIMIT_GL_AGGREGATE]
		      , st.[LIMIT_POLICY_AGGREGATE]
		      , st.[DED_PL]
		      , st.[DED_EBL]
		      , st.[DED_GL]
		      , st.[DEFENSE]
		      , st.[ERP_PERIOD]
		      , st.[ERP_PCT]
		      , st.[ALL_FACILITIES_SAME_LIMIT_DED]
		      , st.[MANAGEMENT_COMPANY]
		      , st.[OWNERSHIP_INTEREST_50]
		      , st.[OWNERSHIP_INTEREST_15]
		      , st.[MAXIMUM_PROCEDURES]
		      , st.[EMPLOY_TYPE_HC_PROFESSIONALS]
		      , st.[LICENSED_STATES_OPERATING]
		      , st.[ANESTHESIA_CLASSA]
		      , st.[ANESTHESIA_CLASSB]
		      , st.[ANESTHESIA_CLASSC]
		      , st.[CLAIMS_AGAINST_APPLICANT]
		      , st.[CLAIMS_AWARE]
		      , st.[ENV_OPERATING_ROOM_SIZE]
		      , st.[ENV_WEEKLY_SPORE_TEST]
		      , st.[ENV_MARK_STERILIZATION]
		      , st.[ENV_STANDARD_DEFIB]
		      , st.[ENV_MEDS_EMERGENCY_CART]
		      , st.[ENV_NARCOTICS_SECURED]
		      , st.[ENV_DATED_NARCOTIC_INV]
		      , st.[ENV_MEDICATIONS_INVENTORIED]
		      , st.[ENV_BLOOD_PROTOCOL]
		      , st.[GEN_SFTY_WRITTEN_PERF_PLAN]
		      , st.[GEN_SFTY_PEER_REVIEW]
		      , st.[GEN_SFTY_CREDENTIALING]
		      , st.[GEN_SFTY_PATIENT_BILL]
		      , st.[GEN_SFTY_POST_ANESTHESIA_REC]
		      , st.[GEN_SFTY_STABILITY_DISCHARGE]
		      , st.[GEN_SFTY_NTL_PATIENT_SAFETY]
		      , st.[ENV_AIRWAYS]
		      , st.[ENV_STORE_AVAILABLE]
		      , st.[ENV_FLUID_VOLUME]
		      , st.[AC_DELIVERED_BY_QUALIFIED]
		      , st.[AC_PHYSICIAN_PRE_SURGERY]
		      , st.[AC_ASSESSED_CARDIAC_OXYGEN]
		      , st.[AC_POST_CARE_AREA]
		      , st.[AC_PROHIBIT_DRIVING]
		      , st.[AC_LICENSED_24HR_STAYS]
		      , st.[OE_CURRENT_HOSP_PRIV]
		      , st.[OE_AGREEMENT_FAMOUS]
		      , st.[OE_CHECK_EMPLOYEE_REFS]
		      , st.[OE_LOCAL_EMERGENCY_TRANSPORT]
		      , st.[OE_BASIC_LIFE_SUPPORT]
		      , st.[OE_PRACTICE_PRIVILEGES]
		      , st.[OE_PATIENT_SELECTION]
		      , st.[OE_CONSENT_PROCESS]
		      , st.[OE_ALCS_AVAILABLE]
		      , st.[OE_POSTOP_INSTRUCTIONS]
		      , st.[INS_COMP_CANCEL_NONRENEW]
		      , st.[CANCEL_NONRENEW_REASON]
		      , st.[CANCEL_NONRENEW_EXPLANATION]
		      , st.[BED_EQUIVALENT]
		      , st.[TOTAL_NUMBER_OF_PROCEDURES]

		  FROM [AW_SRC].[darwin].[DW_POLICY_MMASC] as st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MMASC_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

				WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MMASC] y
							WHERE st.MMASC_SUBID = y.MMASC_SUBID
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
     
