-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SPPL_COVERAGES

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_SPPL_COVERAGES Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		07/28/2015	 Edwin I		 Initial version.  
	**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
	**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

	********************************************************************************************************************/
     	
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL_COVERAGES];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL_COVERAGES]
		    (
				 [PLCY_NBR]
				,[SUBID]
				,[DRAGON_OBJECT_ID]
				,[USER_SESSION_ID]
				,[TRANSACTION_ID]
				,[TIMESTAMP]
				,[ADDITIONAL_INSUREDS]
				,[ANY_ARRANGEMENT_FEES_CONT]
				,[ANY_PROF_DISCIPLINARY_COMP]
				,[BILLING_2_A_COMPL_DEBT_COLL]
				,[BILLING_2_B_COMPL_APPL_COLL]
				,[CLAIMS_2_A_MAKE_COVERAGE_DEC]
				,[CLAIMS_2_B_SET_RESERVES]
				,[CLAIMS_2_C_SETTLE_LOSSES]
				,[CLAIMS_2_D_ENGAGE_STRUCT_SET]
				,[CLAIMS_3_A_PUBLIC_TRADED_INS]
				,[CLAIMS_3_B_PRIVATE_OWNED_INS]
				,[CLAIMS_3_C_CLIENTS_SELF_INS]
				,[CLAIMS_4_A_SAFETY_ENGINEERING]
				,[CLAIMS_4_B_MARINE_SURVEY_WORK]
				,[CLAIMS_A_AUTO_LIABILITY]
				,[CLAIMS_B_AUTO_PHYSICAL_DAMAGE]
				,[CLAIMS_C_PROPERTY_INLAND_MAR]
				,[CLAIMS_D_FIDELITY_SURETY]
				,[CLAIMS_E_PROFESSIONAL_LIAB]
				,[CLAIMS_F_OCEAN_MARINE]
				,[CLAIMS_G_WORKERS_COMP]
				,[CLAIMS_H_LIFE_HEALTH_BENEFITS]
				,[COMPUTER_3_A_COMP_MAINTENANCE]
				,[COMPUTER_3_B_COMP_TECH_SUPP]
				,[COMPUTER_3_C_CUST_SOFT_DEV]
				,[COMPUTER_3_D_PRE_PACK_SOFT_DEV]
				,[COMPUTER_3_E_DATA_PROCESSING]
				,[COMPUTER_3_F_INTERNET_PORTAL]
				,[COMPUTER_3_G_ON_LINE_EXCHANGES]
				,[COMPUTER_3_H_TECH_SYSTEM_ENG]
				,[COMPUTER_3_I_TECH_SYSTEM_INT]
				,[COMPUTER_3_J_WEB_HOSTING]
				,[COMPUTER_3_K_WEB_DESIGN]
				,[COMPUTER_3_L_OTHER]
				,[CONTRACT_PERFORM_PROF_SERV]
				,[DOES_APPL_ANTICIPATE_CHANGE]
				,[DOES_APPL_ENGAGE_REPO_ACTIVITY]
				,[DOES_APPL_PERFORM_UTILIZATION]
				,[DOES_APPL_PLAN_JOINT_VENTURES]
				,[EMPLOYMENT_2_A_ADMIN_PROF_TEST]
				,[EMPLOYMENT_2_B_PERF_BACK_CHECK]
				,[EMPLOYMENT_2_C_PERF_QUALIF]
				,[EMPLOYMENT_A_CORPORATE_EXEC]
				,[EMPLOYMENT_B_DOCTORS]
				,[EMPLOYMENT_C_NURSES]
				,[EMPLOYMENT_D_ARCHITECTS]
				,[EMPLOYMENT_E_LAWYERS]
				,[EMPLOYMENT_F_ACCOUNTANTS]
				,[EMPLOYMENT_G_COMPUTER_PROF]
				,[EMPLOYMENT_H_BOOKKEEPING]
				,[EMPLOYMENT_I_LIGHT_INDUSTRIAL]
				,[EMPLOYMENT_J_HEAVY_INDUSTRIAL]
				,[EMPLOYMENT_K_EDUCATIONAL]
				,[EMPLOYMENT_L_RESEARCH]
				,[EMPLOYMENT_M_CLERICAL]
				,[EMPLOYMENT_N_OTHER]
				,[FRANCHISE_2_A_UTILIZE_SALESPER]
				,[FRANCHISE_2_B_CONDUCT_BACK_CH]
				,[FRANCHISE_2_C_CONDUCT_TRAIN]
				,[FRANCHISE_2_D_HAVE_ESTAB_WR]
				,[FRANCHISE_A_OPERATIONAL_FIN]
				,[FRANCHISE_B_ACQUISITION_FIN]
				,[FRANCHISE_C_EQUIPMENT_SUPP]
				,[FRANCHISE_D_QUALITY_ASSUR_SERV]
				,[FRANCHISE_E_TRAINING_PROGRAMS]
				,[FRANCHISE_F_HUMAN_RES_SERV]
				,[FRANCHISE_G_OTHER_OPER_SUPP]
				,[GROUP_BENEFIT_2_A_PROP_CASUAL]
				,[GROUP_BENEFIT_2_B_TAFT_HARLEY]
				,[GROUP_BENEFIT_2_C_MULTI_EMP]
				,[GROUP_BENEFIT_2_D_SINGLE_EMP]
				,[GROUP_BENEFIT_2_E_PENSION]
				,[GROUP_BENEFIT_2_F_MULTI_TRUST]
				,[GROUP_BENEFIT_2_G_PUBLIC_GOV]
				,[GROUP_BENEFIT_2_H_HEALTH]
				,[GROUP_BENEFIT_2_I_ASSOCIATION]
				,[GROUP_BENEFIT_2_J_CORPORATE]
				,[GROUP_BENEFIT_3_A_PLACE_STOP]
				,[GROUP_BENEFIT_3_B_PLACE_HEALTH]
				,[GROUP_BENEFIT_3_C_RISK_MANAGE]
				,[GROUP_BENEFIT_3_D_CLAIM_AUDIT]
				,[GROUP_BENEFIT_3_E_WORK_COMP]
				,[GROUP_BENEFIT_3_F_DATA_PROCESS]
				,[HAS_APPL_ATTEMPT_COLLECT_DEBT]
				,[HOW_OFTEN_IND_CONT_PROF_LIAB]
				,[IS_APPL_CONTROLLED_BY_PARENT]
				,[PERCENTAGE_CURR_YR_REV_BUS]
				,[PERCENTAGE_CURR_YR_REV_DERIVED]
				,[PERCENTAGE_CURR_YR_REV_INDIV]
				,[TOTAL_REVENUE_CURRENT_YR]
				,[TOTAL_REVENUE_PRIOR_YR]
				,[TOTAL_REVENUE_SECOND_PRIOR_YR]
				,[NUMBER_DISCIPLINARY_ACTIONS]
			 )
			SELECT 
				  att_plcy.PLCY_NBR
				, st.[SPPL_SUBID] as SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[USER_SESSION_ID]
				, st.[TRANSACTION_ID]
				, st.[TIMESTAMP]
				, st.[ADDITIONAL_INSUREDS]
				, st.[ANY_ARRANGEMENT_FEES_CONT]
				, st.[ANY_PROF_DISCIPLINARY_COMP]
				, st.[BILLING_2_A_COMPL_DEBT_COLL]
				, st.[BILLING_2_B_COMPL_APPL_COLL]
				, st.[CLAIMS_2_A_MAKE_COVERAGE_DEC]
				, st.[CLAIMS_2_B_SET_RESERVES]
				, st.[CLAIMS_2_C_SETTLE_LOSSES]
				, st.[CLAIMS_2_D_ENGAGE_STRUCT_SET]
				, st.[CLAIMS_3_A_PUBLIC_TRADED_INS]
				, st.[CLAIMS_3_B_PRIVATE_OWNED_INS]
				, st.[CLAIMS_3_C_CLIENTS_SELF_INS]
				, st.[CLAIMS_4_A_SAFETY_ENGINEERING]
				, st.[CLAIMS_4_B_MARINE_SURVEY_WORK]
				, st.[CLAIMS_A_AUTO_LIABILITY]
				, st.[CLAIMS_B_AUTO_PHYSICAL_DAMAGE]
				, st.[CLAIMS_C_PROPERTY_INLAND_MAR]
				, st.[CLAIMS_D_FIDELITY_SURETY]
				, st.[CLAIMS_E_PROFESSIONAL_LIAB]
				, st.[CLAIMS_F_OCEAN_MARINE]
				, st.[CLAIMS_G_WORKERS_COMP]
				, st.[CLAIMS_H_LIFE_HEALTH_BENEFITS]
				, st.[COMPUTER_3_A_COMP_MAINTENANCE]
				, st.[COMPUTER_3_B_COMP_TECH_SUPP]
				, st.[COMPUTER_3_C_CUST_SOFT_DEV]
				, st.[COMPUTER_3_D_PRE_PACK_SOFT_DEV]
				, st.[COMPUTER_3_E_DATA_PROCESSING]
				, st.[COMPUTER_3_F_INTERNET_PORTAL]
				, st.[COMPUTER_3_G_ON_LINE_EXCHANGES]
				, st.[COMPUTER_3_H_TECH_SYSTEM_ENG]
				, st.[COMPUTER_3_I_TECH_SYSTEM_INT]
				, st.[COMPUTER_3_J_WEB_HOSTING]
				, st.[COMPUTER_3_K_WEB_DESIGN]
				, st.[COMPUTER_3_L_OTHER]
				, st.[CONTRACT_PERFORM_PROF_SERV]
				, st.[DOES_APPL_ANTICIPATE_CHANGE]
				, st.[DOES_APPL_ENGAGE_REPO_ACTIVITY]
				, st.[DOES_APPL_PERFORM_UTILIZATION]
				, st.[DOES_APPL_PLAN_JOINT_VENTURES]
				, st.[EMPLOYMENT_2_A_ADMIN_PROF_TEST]
				, st.[EMPLOYMENT_2_B_PERF_BACK_CHECK]
				, st.[EMPLOYMENT_2_C_PERF_QUALIF]
				, st.[EMPLOYMENT_A_CORPORATE_EXEC]
				, st.[EMPLOYMENT_B_DOCTORS]
				, st.[EMPLOYMENT_C_NURSES]
				, st.[EMPLOYMENT_D_ARCHITECTS]
				, st.[EMPLOYMENT_E_LAWYERS]
				, st.[EMPLOYMENT_F_ACCOUNTANTS]
				, st.[EMPLOYMENT_G_COMPUTER_PROF]
				, st.[EMPLOYMENT_H_BOOKKEEPING]
				, st.[EMPLOYMENT_I_LIGHT_INDUSTRIAL]
				, st.[EMPLOYMENT_J_HEAVY_INDUSTRIAL]
				, st.[EMPLOYMENT_K_EDUCATIONAL]
				, st.[EMPLOYMENT_L_RESEARCH]
				, st.[EMPLOYMENT_M_CLERICAL]
				, st.[EMPLOYMENT_N_OTHER]
				, st.[FRANCHISE_2_A_UTILIZE_SALESPER]
				, st.[FRANCHISE_2_B_CONDUCT_BACK_CH]
				, st.[FRANCHISE_2_C_CONDUCT_TRAIN]
				, st.[FRANCHISE_2_D_HAVE_ESTAB_WR]
				, st.[FRANCHISE_A_OPERATIONAL_FIN]
				, st.[FRANCHISE_B_ACQUISITION_FIN]
				, st.[FRANCHISE_C_EQUIPMENT_SUPP]
				, st.[FRANCHISE_D_QUALITY_ASSUR_SERV]
				, st.[FRANCHISE_E_TRAINING_PROGRAMS]
				, st.[FRANCHISE_F_HUMAN_RES_SERV]
				, st.[FRANCHISE_G_OTHER_OPER_SUPP]
				, st.[GROUP_BENEFIT_2_A_PROP_CASUAL]
				, st.[GROUP_BENEFIT_2_B_TAFT_HARLEY]
				, st.[GROUP_BENEFIT_2_C_MULTI_EMP]
				, st.[GROUP_BENEFIT_2_D_SINGLE_EMP]
				, st.[GROUP_BENEFIT_2_E_PENSION]
				, st.[GROUP_BENEFIT_2_F_MULTI_TRUST]
				, st.[GROUP_BENEFIT_2_G_PUBLIC_GOV]
				, st.[GROUP_BENEFIT_2_H_HEALTH]
				, st.[GROUP_BENEFIT_2_I_ASSOCIATION]
				, st.[GROUP_BENEFIT_2_J_CORPORATE]
				, st.[GROUP_BENEFIT_3_A_PLACE_STOP]
				, st.[GROUP_BENEFIT_3_B_PLACE_HEALTH]
				, st.[GROUP_BENEFIT_3_C_RISK_MANAGE]
				, st.[GROUP_BENEFIT_3_D_CLAIM_AUDIT]
				, st.[GROUP_BENEFIT_3_E_WORK_COMP]
				, st.[GROUP_BENEFIT_3_F_DATA_PROCESS]
				, st.[HAS_APPL_ATTEMPT_COLLECT_DEBT]
				, st.[HOW_OFTEN_IND_CONT_PROF_LIAB]
				, st.[IS_APPL_CONTROLLED_BY_PARENT]
				, st.[PERCENTAGE_CURR_YR_REV_BUS]
				, st.[PERCENTAGE_CURR_YR_REV_DERIVED]
				, st.[PERCENTAGE_CURR_YR_REV_INDIV]
				, st.[TOTAL_REVENUE_CURRENT_YR]
				, st.[TOTAL_REVENUE_PRIOR_YR]
				, st.[TOTAL_REVENUE_SECOND_PRIOR_YR]
				, st.[NUMBER_DISCIPLINARY_ACTIONS]
		
		  FROM [AW_SRC].[darwin].[DW_POLICY_SPPL_COVERAGES] as st
							
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SPPL_SUBID
					AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
				st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_SPPL_COVERAGES] y
						WHERE st.SPPL_SUBID = y.SPPL_SUBID 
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
     
