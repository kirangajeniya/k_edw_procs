-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_HARTAN

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_HARTAN
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_HARTAN
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_HARTAN Table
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
     
				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_HARTAN];
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_HARTAN]
					(
						[PLCY_NBR]
					   ,[SUBID]
					   ,[TIMESTAMP]
					   ,[SIC_CODE]
					   ,[EXPOSURE_TYPE]
					   ,[EXPOSURE_AMOUNT]
					   ,[ISO_CLASS_CODE]
					   ,[ISO_CLASS_DESCR]
					   ,[TERRITORY_CODE]
					   ,[EXPERIENCE_MOD]
					   ,[SCHEDULE_MOD]
					   ,[LCM]
					   ,[FINAL_PREM_OPS_RATE]
					   ,[FINAL_PRODUCTS_RATE]
					   ,[PREMTOTALPREMIUM]
					   ,[PRODTOTALPREMIUM]
					   ,[GL_AGGREGATE_LIMIT]
					   ,[PRODUCTS_COMPLETED_OPS_LIMIT]
					   ,[GL_LIMIT_EACH_OCC_LIMIT]
					   ,[DAMAGE_TO_PREMISES_LIMIT]
					   ,[MEDICAL_EXPENSES_LIMIT]
					   ,[PA_INJURY_LIMIT]
					   ,[DEDUCTIBLE]
					   ,[RETENTION]
					   ,[OPTIONAL_ENDORSEMENT_1]
					   ,[OPTIONAL_ENDORSEMENT_2]
					   ,[OPTIONAL_ENDORSEMENT_3]
					   ,[OPTIONAL_ENDORSEMENT_4]
					   ,[OPTIONAL_ENDORSEMENT_5]
					   ,[OPTIONAL_ENDORSEMENT_6]
					   ,[OPTIONAL_ENDORSEMENT_7]
					   ,[OPTIONAL_ENDORSEMENT_8]
					   ,[OPTIONAL_ENDORSEMENT_9]
					   ,[OPTIONAL_ENDORSEMENT_10]
					   ,[OPTIONAL_ENDORSEMENT_11]
					   ,[OPTIONAL_ENDORSEMENT_12]
					   ,[OPTIONAL_ENDORSEMENT_13]
					   ,[OPTIONAL_ENDORSEMENT_14]
					   ,[OPTIONAL_ENDORSEMENT_15]
					   ,[OPTIONAL_ENDORSEMENT_16]
					   ,[OPTIONAL_ENDORSEMENT_17]
					   ,[OPTIONAL_ENDORSEMENT_18]
					   ,[OPTIONAL_ENDORSEMENT_19]
					   ,[OPTIONAL_ENDORSEMENT_20]
					   ,[OPTIONAL_ENDORSEMENT_21]
					   ,[OPTIONAL_ENDORSEMENT_22]
					   ,[OPTIONAL_ENDORSEMENT_23]
					   ,[OPTIONAL_ENDORSEMENT_24]
					   ,[OPTIONAL_ENDORSEMENT_25]
					   ,[OPTIONAL_ENDORSEMENT_26]
					   ,[OPTIONAL_ENDORSEMENT_27]
					   ,[OPTIONAL_ENDORSEMENT_28]
					   ,[OPTIONAL_ENDORSEMENT_29]
					   ,[OPTIONAL_ENDORSEMENT_30]
					   ,[OPTIONAL_ENDORSEMENT_31]
					   ,[OPTIONAL_ENDORSEMENT_32]
					   ,[OPTIONAL_ENDORSEMENT_33]
					   ,[OPTIONAL_ENDORSEMENT_34]
					   ,[OPTIONAL_ENDORSEMENT_35]
					   ,[OPTIONAL_ENDORSEMENT_36]
					   ,[OPTIONAL_ENDORSEMENT_37]
					   ,[OPTIONAL_ENDORSEMENT_38]
					   ,[OPTIONAL_ENDORSEMENT_39]
					   ,[OPTIONAL_ENDORSEMENT_40]
					   ,[OPTIONAL_ENDORSEMENT_41]
					   ,[OPTIONAL_ENDORSEMENT_42]
					   ,[OPTIONAL_ENDORSEMENT_43]
					   ,[OPTIONAL_ENDORSEMENT_44]
					   ,[OPTIONAL_ENDORSEMENT_45]
					   ,[REV_ASBESTOS_LEAD_ABATEMENT]
					   ,[REV_AST_INSTALL_REMOVAL_MAINT]
					   ,[REV_COMMERCIAL_MOLD_ABATEMENT]
					   ,[REV_CONSTRUCT_OR_PROJ_MGMT_ENV]
					   ,[REV_DREDGING_REMEDIAL]
					   ,[REV_EMERGENCY_RESP_CLEANUP]
					   ,[REV_HAZARD_MATERIAL_REMED]
					   ,[REV_LANDFILL_CONST_EXP_CAP]
					   ,[REV_RESIDENT_MOLD_ABATEMENT]
					   ,[REV_TESTING_AND_SAMPLING]
					   ,[REV_TRANSP_ASSOC_ENVIR_OPS]
					   ,[REV_UST_INSTALL_REMOV_MAINT]
					   ,[REV_OTHER_ENVIR_CONTRACT_OPS]
					   ,[REV_CARPENTRY_FRAMING]
					   ,[REV_COMMERCIAL_CONSTRUCTION]
					   ,[REV_CONSTRUCT_PROJECT_MGMT]
					   ,[REV_DEMOLITION_DISMANTLING]
					   ,[REV_DREDGING]
					   ,[REV_DRILLING_TUNNELING]
					   ,[REV_ELECTRICAL]
					   ,[REV_ENERGY_UTILITY_SERV_MAINT]
					   ,[REV_EXCAVATION_OR_GRADING]
					   ,[REV_HVAC_MECHANICAL]
					   ,[REV_INDUSTRIAL_CLEANING]
					   ,[REV_MARINE_CONSTRUCT_SERVICE]
					   ,[REV_OPS_MAINT_FAC_OWNED_OTHER]
					   ,[REV_PAINTING_COATINGS_APP]
					   ,[REV_PESTICIDE_HERBICIDE_FERT]
					   ,[REV_PIPELN_RAILRD_CONST_MAINT]
					   ,[REV_PLUMBING]
					   ,[REV_RESIDENTIAL_CONSTRUCTION]
					   ,[REV_RESTORATION_CONTRACTORS]
					   ,[REV_ROOFING_INSULATION]
					   ,[REV_STEEL_ERECTION]
					   ,[REV_STREET_ROAD_OTHER_INFRA]
					   ,[REV_TRANSPORTATION]
					   ,[REV_OTHER_NON_ENVIR_CONTRACT]
					   ,[REV_SIZE_FACTOR]
					   ,[SUBCONTRAC_REV_FACT]
					   ,[OWNED_OR_OPERATED_FAC_FACT]
					   ,[SAFETY_PRACTICES_FACTOR]
					   ,[SUB_CONSULT_REV_SUB_CONTRACT]
					   ,[CONTRACT_AGREEMENT_FACTOR]
					   ,[STAFF_FACTOR]
					   ,[DISCIPLINARY_ACTIONS_FACTOR]
					   ,[TERMINATED_PROJECTS_FACTOR]
					   ,[CLAIM_HISTORY_FACTOR]
					   ,[RETRO_DATE_FACTOR]
					   ,[RETRO_DATE_PREMIUM]
					)
				 SELECT 
					att_plcy.PLCY_NBR as PLCY_NBR 
					  , st.HARTAN_SUBID AS SUBID
					  , st.TIMESTAMP
					  , st.SIC_CODE
					  , st.EXPOSURE_TYPE
					  , st.EXPOSURE_AMOUNT
					  , st.ISO_CLASS_CODE
					  , st.ISO_CLASS_DESCR
					  , st.TERRITORY_CODE
					  , st.EXPERIENCE_MOD
					  , st.SCHEDULE_MOD
					  , st.LCM
					  , st.FINAL_PREM_OPS_RATE
					  , st.FINAL_PRODUCTS_RATE
					  , st.PREMTOTALPREMIUM
					  , st.PRODTOTALPREMIUM
					  , st.GL_AGGREGATE_LIMIT
					  , st.PRODUCTS_COMPLETED_OPS_LIMIT
					  , st.GL_LIMIT_EACH_OCC_LIMIT
					  , st.DAMAGE_TO_PREMISES_LIMIT
					  , st.MEDICAL_EXPENSES_LIMIT
					  , st.PA_INJURY_LIMIT
					  , st.DEDUCTIBLE
					  , st.RETENTION
					  , st.OPTIONAL_ENDORSEMENT_1
					  , st.OPTIONAL_ENDORSEMENT_2
					  , st.OPTIONAL_ENDORSEMENT_3
					  , st.OPTIONAL_ENDORSEMENT_4
					  , st.OPTIONAL_ENDORSEMENT_5
					  , st.OPTIONAL_ENDORSEMENT_6
					  , st.OPTIONAL_ENDORSEMENT_7
					  , st.OPTIONAL_ENDORSEMENT_8
					  , st.OPTIONAL_ENDORSEMENT_9
					  , st.OPTIONAL_ENDORSEMENT_10
					  , st.OPTIONAL_ENDORSEMENT_11
					  , st.OPTIONAL_ENDORSEMENT_12
					  , st.OPTIONAL_ENDORSEMENT_13
					  , st.OPTIONAL_ENDORSEMENT_14
					  , st.OPTIONAL_ENDORSEMENT_15
					  , st.OPTIONAL_ENDORSEMENT_16
					  , st.OPTIONAL_ENDORSEMENT_17
					  , st.OPTIONAL_ENDORSEMENT_18
					  , st.OPTIONAL_ENDORSEMENT_19
					  , st.OPTIONAL_ENDORSEMENT_20
					  , st.OPTIONAL_ENDORSEMENT_21
					  , st.OPTIONAL_ENDORSEMENT_22
					  , st.OPTIONAL_ENDORSEMENT_23
					  , st.OPTIONAL_ENDORSEMENT_24
					  , st.OPTIONAL_ENDORSEMENT_25
					  , st.OPTIONAL_ENDORSEMENT_26
					  , st.OPTIONAL_ENDORSEMENT_27
					  , st.OPTIONAL_ENDORSEMENT_28
					  , st.OPTIONAL_ENDORSEMENT_29
					  , st.OPTIONAL_ENDORSEMENT_30
					  , st.OPTIONAL_ENDORSEMENT_31
					  , st.OPTIONAL_ENDORSEMENT_32
					  , st.OPTIONAL_ENDORSEMENT_33
					  , st.OPTIONAL_ENDORSEMENT_34
					  , st.OPTIONAL_ENDORSEMENT_35
					  , st.OPTIONAL_ENDORSEMENT_36
					  , st.OPTIONAL_ENDORSEMENT_37
					  , st.OPTIONAL_ENDORSEMENT_38
					  , st.OPTIONAL_ENDORSEMENT_39
					  , st.OPTIONAL_ENDORSEMENT_40
					  , st.OPTIONAL_ENDORSEMENT_41
					  , st.OPTIONAL_ENDORSEMENT_42
					  , st.OPTIONAL_ENDORSEMENT_43
					  , st.OPTIONAL_ENDORSEMENT_44
					  , st.OPTIONAL_ENDORSEMENT_45
					  , st.REV_ASBESTOS_LEAD_ABATEMENT
					  , st.REV_AST_INSTALL_REMOVAL_MAINT
					  , st.REV_COMMERCIAL_MOLD_ABATEMENT
					  , st.REV_CONSTRUCT_OR_PROJ_MGMT_ENV
					  , st.REV_DREDGING_REMEDIAL
					  , st.REV_EMERGENCY_RESP_CLEANUP
					  , st.REV_HAZARD_MATERIAL_REMED
					  , st.REV_LANDFILL_CONST_EXP_CAP
					  , st.REV_RESIDENT_MOLD_ABATEMENT
					  , st.REV_TESTING_AND_SAMPLING
					  , st.REV_TRANSP_ASSOC_ENVIR_OPS
					  , st.REV_UST_INSTALL_REMOV_MAINT
					  , st.REV_OTHER_ENVIR_CONTRACT_OPS
					  , st.REV_CARPENTRY_FRAMING
					  , st.REV_COMMERCIAL_CONSTRUCTION
					  , st.REV_CONSTRUCT_PROJECT_MGMT
					  , st.REV_DEMOLITION_DISMANTLING
					  , st.REV_DREDGING
					  , st.REV_DRILLING_TUNNELING
					  , st.REV_ELECTRICAL
					  , st.REV_ENERGY_UTILITY_SERV_MAINT
					  , st.REV_EXCAVATION_OR_GRADING
					  , st.REV_HVAC_MECHANICAL
					  , st.REV_INDUSTRIAL_CLEANING
					  , st.REV_MARINE_CONSTRUCT_SERVICE
					  , st.REV_OPS_MAINT_FAC_OWNED_OTHER
					  , st.REV_PAINTING_COATINGS_APP
					  , st.REV_PESTICIDE_HERBICIDE_FERT
					  , st.REV_PIPELN_RAILRD_CONST_MAINT
					  , st.REV_PLUMBING
					  , st.REV_RESIDENTIAL_CONSTRUCTION
					  , st.REV_RESTORATION_CONTRACTORS
					  , st.REV_ROOFING_INSULATION
					  , st.REV_STEEL_ERECTION
					  , st.REV_STREET_ROAD_OTHER_INFRA
					  , st.REV_TRANSPORTATION
					  , st.REV_OTHER_NON_ENVIR_CONTRACT
					  , st.REV_SIZE_FACTOR
					  , st.SUBCONTRAC_REV_FACT
					  , st.OWNED_OR_OPERATED_FAC_FACT
					  , st.SAFETY_PRACTICES_FACTOR
					  , st.SUB_CONSULT_REV_SUB_CONTRACT
					  , st.CONTRACT_AGREEMENT_FACTOR
					  , st.STAFF_FACTOR
					  , st.DISCIPLINARY_ACTIONS_FACTOR
					  , st.TERMINATED_PROJECTS_FACTOR
					  , st.CLAIM_HISTORY_FACTOR
					  , st.RETRO_DATE_FACTOR
					  , st.RETRO_DATE_PREMIUM

				  FROM AW_SRC.darwin.DW_POLICY_HARTAN as st
						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.HARTAN_SUBID
							AND att_plcy.END_DATE = '12/31/9999'

				  WHERE    att_plcy.PLCY_NBR IS NOT NULL ;


                             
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
     
