-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_case


--exec aw_Src.ebao.usp_load_claim_t_clm_case

CREATE PROCEDURE ebao.usp_load_claim_t_clm_case

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_case
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
 	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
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


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_case_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_case_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_case_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[case_id] [numeric](19, 0) NOT NULL,
	[claim_no] [nvarchar](60) NOT NULL,
	[case_organ_id] [numeric](19, 0) NULL,
	[insure_organ_id] [numeric](19, 0) NULL,
	[process_organ_id] [numeric](19, 0) NULL,
	[policy_no] [nvarchar](60) NULL,
	[insured_name] [nvarchar](max) NULL,
	[loss_cause] [nvarchar](30) NULL,
	[accident_time] [datetime2](6) NULL,
	[notice_time] [datetime2](6) NULL,
	[register_time] [datetime2](6) NOT NULL,
	[caller_name] [nvarchar](200) NULL,
	[caller_type] [nvarchar](20) NULL,
	[caller_phone] [nvarchar](60) NULL,
	[contact_name] [nvarchar](200) NULL,
	[contact_type] [nvarchar](10) NULL,
	[contact_phone] [nvarchar](60) NULL,
	[accident_place] [nvarchar](max) NULL,
	[accident_desc] [nvarchar](max) NULL,
	[case_status] [nvarchar](20) NOT NULL,
	[accident_code] [nvarchar](30) NULL,
	[accident_district] [numeric](19, 0) NULL,
	[agent_tel] [nvarchar](60) NULL,
	[police_station] [nvarchar](max) NULL,
	[police_statement_no] [nvarchar](100) NULL,
	[police_statement_date] [datetime2](6) NULL,
	[police_remark] [nvarchar](max) NULL,
	[dc_flag] [nvarchar](1) NULL,
	[insured_liability] [numeric](10, 2) NULL,
	[product_code] [nvarchar](20) NULL,
	[validation_decision] [nvarchar](1) NULL,
	[validation_date] [datetime2](6) NULL,
	[validation_remark] [nvarchar](max) NULL,
	[ext_claim_no] [nvarchar](60) NULL,
	[fnol_type] [nvarchar](10) NOT NULL,
	[loss_status] [nvarchar](60) NULL,
	[salvage_status] [nvarchar](60) NULL,
	[subrogation_status] [nvarchar](60) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[currency_code] [nvarchar](3) NULL,
	[last_review_date] [datetime2](6) NULL,
	[accident_country_code] [nvarchar](10) NULL,
	[accident_region_id] [numeric](10, 0) NULL,
	[accident_address] [nvarchar](max) NULL,
	[insurance_type] [nvarchar](10) NULL,
	[reporter_email] [nvarchar](60) NULL,
	[date_reported_insured] [datetime2](6) NULL,
	[claims_made] [nvarchar](4) NULL,
	[owner_id] [numeric](19, 0) NULL,
	[reserve_exchange_rate] [numeric](12, 6) NULL,
	[review_date] [datetime2](6) NULL,
	[claim_type] [nvarchar](10) NULL,
	[contact_email] [nvarchar](60) NULL,
	[insured_type] [nvarchar](20) NULL,
	[insured_id] [numeric](19, 0) NULL,
	[policy_type_code] [nvarchar](20) NULL,
	[reject_reason] [nvarchar](20) NULL,
	[accident_street] [nvarchar](100) NULL,
	[accident_town] [nvarchar](100) NULL,
	[accident_city] [nvarchar](100) NULL,
	[postal_code] [nvarchar](100) NULL,
	[fraud_status] [nvarchar](10) NULL,
	[police_report] [nvarchar](max) NULL,
	[officer1] [nvarchar](max) NULL,
	[badge1] [nvarchar](max) NULL,
	[officer2] [nvarchar](max) NULL,
	[badge2] [nvarchar](max) NULL,
	[migration_remark] [nvarchar](max) NULL,
	[recover_from] [nvarchar](255) NULL,
	[fp_driver_id] [numeric](19, 0) NULL,
	[fp_driver_birth_date] [datetime2](6) NULL,
	[fp_tel_no] [nvarchar](20) NULL,
	[contact_person_email] [nvarchar](60) NULL,
	[status_change_time] [datetime2](0) NULL,
	[lead_claim_owner] [nvarchar](100) NULL,
	[closure_reason] [nvarchar](max) NULL,
	[closure_remarks] [nvarchar](max) NULL,
	[reinsurance_claim] [nvarchar](100) NULL,
	[broker_refernce] [nvarchar](100) NULL,
	[los_closure_reason] [nvarchar](max) NULL,
	[los_closure_remarks] [nvarchar](max) NULL,
	[sal_closure_reason] [nvarchar](max) NULL,
	[sal_closure_remarks] [nvarchar](max) NULL,
	[sub_closure_reason] [nvarchar](max) NULL,
	[sub_closure_remarks] [nvarchar](max) NULL,
	[ceding_company_reference] [nvarchar](60) NULL,
	[maintenance_period_date] [datetime2](0) NULL,
	[cat_code] [nvarchar](max) NULL,
	[product_line_code] [nvarchar](30) NULL,
	[region_source] [tinyint] NOT NULL,
	[sub_cause_of_loss_code] [nvarchar](30) NULL,
	[sub_cause_of_loss_name] [nvarchar](200) NULL,
	[mom_ireport_ref_no] [nvarchar](120) NULL,
	[mom_claim_ref_no] [nvarchar](120) NULL,
	[ir_route_date] [nvarchar](120) NULL,
	[mom_case_type] [nvarchar](120) NULL,
	[mom_case_status] [nvarchar](120) NULL,
	[mom_accidentloc_code] [nvarchar](120) NULL,
	[is_doa_correct] [nvarchar](120) NULL,
	[medical_expense_paid] [nvarchar](120) NULL,
	[outpatient_days] [nvarchar](120) NULL,
	[hospitalization_days] [nvarchar](120) NULL,
	[lightduty_days] [nvarchar](120) NULL,
	[mcwages_paid] [nvarchar](120) NULL,
	[batch_prt] [nvarchar](120) NULL,
	[next_review_date] [nvarchar](120) NULL,
	[hospitalised] [nvarchar](120) NULL,
	[emp_no] [nvarchar](120) NULL,
	[tran_date] [nvarchar](120) NULL,
	[dv_recp_date] [nvarchar](120) NULL,
	[mom_auto_created] [nvarchar](1) NULL,
	[new_regime] [nvarchar](1) NULL,
	[eff_time] [nvarchar](50) NULL,
	[is_prima_facie_admissibility] [nvarchar](10) NULL,
	[admissibility_reason] [nvarchar](100) NULL,
	[is_doa_outside_policy] [nvarchar](1) NULL,
	[is_policy_retrived] [nvarchar](50) NULL,
	[is_create_by_modified_dol] [nvarchar](10) NULL,
	[ASSUMED_PERCENTAGE] [decimal](19, 2) NULL,
	[mom_policy_no] [nvarchar](60) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_case target
            USING 
            ( SELECT 
				[case_id],
				[claim_no],
				[case_organ_id],
				[insure_organ_id],
				[process_organ_id],
				[policy_no],
				[insured_name],
				[loss_cause],
				[accident_time],
				[notice_time],
				[register_time],
				[caller_name],
				[caller_type],
				[caller_phone],
				[contact_name],
				[contact_type],
				[contact_phone],
				[accident_place],
				[accident_desc],
				[case_status],
				[accident_code],
				[accident_district],
				[agent_tel],
				[police_station],
				[police_statement_no],
				[police_statement_date],
				[police_remark],
				[dc_flag],
				[insured_liability],
				[product_code],
				[validation_decision],
				[validation_date],
				[validation_remark],
				[ext_claim_no],
				[fnol_type],
				[loss_status],
				[salvage_status],
				[subrogation_status],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[currency_code],
				[last_review_date],
				[accident_country_code],
				[accident_region_id],
				[accident_address],
				[insurance_type],
				[reporter_email],
				[date_reported_insured],
				[claims_made],
				[owner_id],
				[reserve_exchange_rate],
				[review_date],
				[claim_type],
				[contact_email],
				[insured_type],
				[insured_id],
				[policy_type_code],
				[reject_reason],
				[accident_street],
				[accident_town],
				[accident_city],
				[postal_code],
				[fraud_status],
				[police_report],
				[officer1],
				[badge1],
				[officer2],
				[badge2],
				[migration_remark],
				[recover_from],
				[fp_driver_id],
				[fp_driver_birth_date],
				[fp_tel_no],
				[contact_person_email],
				[status_change_time],
				[lead_claim_owner],
				[closure_reason],
				[closure_remarks],
				[reinsurance_claim],
				[broker_refernce],
				[los_closure_reason],
				[los_closure_remarks],
				[sal_closure_reason],
				[sal_closure_remarks],
				[sub_closure_reason],
				[sub_closure_remarks],
				[ceding_company_reference],
				[maintenance_period_date],
				[cat_code],
				[product_line_code],
				[region_source],
				[sub_cause_of_loss_code],
				[sub_cause_of_loss_name],
				[mom_ireport_ref_no],
				[mom_claim_ref_no],
				[ir_route_date],
				[mom_case_type],
				[mom_case_status],
				[mom_accidentloc_code],
				[is_doa_correct],
				[medical_expense_paid],
				[outpatient_days],
				[hospitalization_days],
				[lightduty_days],
				[mcwages_paid],
				[batch_prt],
				[next_review_date],
				[hospitalised],
				[emp_no],
				[tran_date],
				[dv_recp_date],
				[mom_auto_created],
				[new_regime],
				[eff_time],
				[is_prima_facie_admissibility],
				[admissibility_reason],
				[is_doa_outside_policy],
				[is_policy_retrived],
				[is_create_by_modified_dol],
				[ASSUMED_PERCENTAGE],
				[mom_policy_no]

              FROM aw_stg.ebao.claim_t_clm_case_Latest
			  --FROM aw_src.ebao.claim_t_clm_case_Source
            ) src
            ON ( target.[case_id] = src.[case_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [case_id],	[claim_no],	[case_organ_id],	[insure_organ_id],	[process_organ_id],	[policy_no],	[insured_name],	[loss_cause],	[accident_time],	[notice_time],	[register_time],	[caller_name],	[caller_type],	[caller_phone],	[contact_name],	[contact_type],	[contact_phone],	[accident_place],	[accident_desc],	[case_status],	[accident_code],	[accident_district],	[agent_tel],	[police_station],	[police_statement_no],	[police_statement_date],	[police_remark],	[dc_flag],	[insured_liability],	[product_code],	[validation_decision],	[validation_date],	[validation_remark],	[ext_claim_no],	[fnol_type],	[loss_status],	[salvage_status],	[subrogation_status],	[dynamic_fields],	[business_object_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[currency_code],	[last_review_date],	[accident_country_code],	[accident_region_id],	[accident_address],	[insurance_type],	[reporter_email],	[date_reported_insured],	[claims_made],	[owner_id],	[reserve_exchange_rate],	[review_date],	[claim_type],	[contact_email],	[insured_type],	[insured_id],	[policy_type_code],	[reject_reason],	[accident_street],	[accident_town],	[accident_city],	[postal_code],	[fraud_status],	[police_report],	[officer1],	[badge1],	[officer2],	[badge2],	[migration_remark],	[recover_from],	[fp_driver_id],	[fp_driver_birth_date],	[fp_tel_no],	[contact_person_email],	[status_change_time],	[lead_claim_owner],	[closure_reason],	[closure_remarks],	[reinsurance_claim],	[broker_refernce],	[los_closure_reason],	[los_closure_remarks],	[sal_closure_reason],	[sal_closure_remarks],	[sub_closure_reason],	[sub_closure_remarks],	[ceding_company_reference],	[maintenance_period_date],	[cat_code],	[product_line_code],	[region_source],	[sub_cause_of_loss_code],	[sub_cause_of_loss_name],	[mom_ireport_ref_no],	[mom_claim_ref_no],	[ir_route_date],	[mom_case_type],	[mom_case_status],	[mom_accidentloc_code],	[is_doa_correct],	[medical_expense_paid],	[outpatient_days],	[hospitalization_days],	[lightduty_days],	[mcwages_paid],	[batch_prt],	[next_review_date],	[hospitalised],	[emp_no],	[tran_date],	[dv_recp_date],	[mom_auto_created],	[new_regime],	[eff_time],	[is_prima_facie_admissibility],	[admissibility_reason],	[is_doa_outside_policy],	[is_policy_retrived],	[is_create_by_modified_dol],	[ASSUMED_PERCENTAGE],	[mom_policy_no]
			        )
             VALUES ( src.[case_id],	src.[claim_no],	src.[case_organ_id],	src.[insure_organ_id],	src.[process_organ_id],	src.[policy_no],	src.[insured_name],	src.[loss_cause],	src.[accident_time],	src.[notice_time],	src.[register_time],	src.[caller_name],	src.[caller_type],	src.[caller_phone],	src.[contact_name],	src.[contact_type],	src.[contact_phone],	src.[accident_place],	src.[accident_desc],	src.[case_status],	src.[accident_code],	src.[accident_district],	src.[agent_tel],	src.[police_station],	src.[police_statement_no],	src.[police_statement_date],	src.[police_remark],	src.[dc_flag],	src.[insured_liability],	src.[product_code],	src.[validation_decision],	src.[validation_date],	src.[validation_remark],	src.[ext_claim_no],	src.[fnol_type],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[currency_code],	src.[last_review_date],	src.[accident_country_code],	src.[accident_region_id],	src.[accident_address],	src.[insurance_type],	src.[reporter_email],	src.[date_reported_insured],	src.[claims_made],	src.[owner_id],	src.[reserve_exchange_rate],	src.[review_date],	src.[claim_type],	src.[contact_email],	src.[insured_type],	src.[insured_id],	src.[policy_type_code],	src.[reject_reason],	src.[accident_street],	src.[accident_town],	src.[accident_city],	src.[postal_code],	src.[fraud_status],	src.[police_report],	src.[officer1],	src.[badge1],	src.[officer2],	src.[badge2],	src.[migration_remark],	src.[recover_from],	src.[fp_driver_id],	src.[fp_driver_birth_date],	src.[fp_tel_no],	src.[contact_person_email],	src.[status_change_time],	src.[lead_claim_owner],	src.[closure_reason],	src.[closure_remarks],	src.[reinsurance_claim],	src.[broker_refernce],	src.[los_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_reason],	src.[sal_closure_remarks],	src.[sub_closure_reason],	src.[sub_closure_remarks],	src.[ceding_company_reference],	src.[maintenance_period_date],	src.[cat_code],	src.[product_line_code],	src.[region_source],	src.[sub_cause_of_loss_code],	src.[sub_cause_of_loss_name],	src.[mom_ireport_ref_no],	src.[mom_claim_ref_no],	src.[ir_route_date],	src.[mom_case_type],	src.[mom_case_status],	src.[mom_accidentloc_code],	src.[is_doa_correct],	src.[medical_expense_paid],	src.[outpatient_days],	src.[hospitalization_days],	src.[lightduty_days],	src.[mcwages_paid],	src.[batch_prt],	src.[next_review_date],	src.[hospitalised],	src.[emp_no],	src.[tran_date],	src.[dv_recp_date],	src.[mom_auto_created],	src.[new_regime],	src.[eff_time],	src.[is_prima_facie_admissibility],	src.[admissibility_reason],	src.[is_doa_outside_policy],	src.[is_policy_retrived],	src.[is_create_by_modified_dol],	src.[ASSUMED_PERCENTAGE],	src.[mom_policy_no]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[case_id] = src.[case_id],
				target.[claim_no] = src.[claim_no],
				target.[case_organ_id] = src.[case_organ_id],
				target.[insure_organ_id] = src.[insure_organ_id],
				target.[process_organ_id] = src.[process_organ_id],
				target.[policy_no] = src.[policy_no],
				target.[insured_name] = src.[insured_name],
				target.[loss_cause] = src.[loss_cause],
				target.[accident_time] = src.[accident_time],
				target.[notice_time] = src.[notice_time],
				target.[register_time] = src.[register_time],
				target.[caller_name] = src.[caller_name],
				target.[caller_type] = src.[caller_type],
				target.[caller_phone] = src.[caller_phone],
				target.[contact_name] = src.[contact_name],
				target.[contact_type] = src.[contact_type],
				target.[contact_phone] = src.[contact_phone],
				target.[accident_place] = src.[accident_place],
				target.[accident_desc] = src.[accident_desc],
				target.[case_status] = src.[case_status],
				target.[accident_code] = src.[accident_code],
				target.[accident_district] = src.[accident_district],
				target.[agent_tel] = src.[agent_tel],
				target.[police_station] = src.[police_station],
				target.[police_statement_no] = src.[police_statement_no],
				target.[police_statement_date] = src.[police_statement_date],
				target.[police_remark] = src.[police_remark],
				target.[dc_flag] = src.[dc_flag],
				target.[insured_liability] = src.[insured_liability],
				target.[product_code] = src.[product_code],
				target.[validation_decision] = src.[validation_decision],
				target.[validation_date] = src.[validation_date],
				target.[validation_remark] = src.[validation_remark],
				target.[ext_claim_no] = src.[ext_claim_no],
				target.[fnol_type] = src.[fnol_type],
				target.[loss_status] = src.[loss_status],
				target.[salvage_status] = src.[salvage_status],
				target.[subrogation_status] = src.[subrogation_status],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[currency_code] = src.[currency_code],
				target.[last_review_date] = src.[last_review_date],
				target.[accident_country_code] = src.[accident_country_code],
				target.[accident_region_id] = src.[accident_region_id],
				target.[accident_address] = src.[accident_address],
				target.[insurance_type] = src.[insurance_type],
				target.[reporter_email] = src.[reporter_email],
				target.[date_reported_insured] = src.[date_reported_insured],
				target.[claims_made] = src.[claims_made],
				target.[owner_id] = src.[owner_id],
				target.[reserve_exchange_rate] = src.[reserve_exchange_rate],
				target.[review_date] = src.[review_date],
				target.[claim_type] = src.[claim_type],
				target.[contact_email] = src.[contact_email],
				target.[insured_type] = src.[insured_type],
				target.[insured_id] = src.[insured_id],
				target.[policy_type_code] = src.[policy_type_code],
				target.[reject_reason] = src.[reject_reason],
				target.[accident_street] = src.[accident_street],
				target.[accident_town] = src.[accident_town],
				target.[accident_city] = src.[accident_city],
				target.[postal_code] = src.[postal_code],
				target.[fraud_status] = src.[fraud_status],
				target.[police_report] = src.[police_report],
				target.[officer1] = src.[officer1],
				target.[badge1] = src.[badge1],
				target.[officer2] = src.[officer2],
				target.[badge2] = src.[badge2],
				target.[migration_remark] = src.[migration_remark],
				target.[recover_from] = src.[recover_from],
				target.[fp_driver_id] = src.[fp_driver_id],
				target.[fp_driver_birth_date] = src.[fp_driver_birth_date],
				target.[fp_tel_no] = src.[fp_tel_no],
				target.[contact_person_email] = src.[contact_person_email],
				target.[status_change_time] = src.[status_change_time],
				target.[lead_claim_owner] = src.[lead_claim_owner],
				target.[closure_reason] = src.[closure_reason],
				target.[closure_remarks] = src.[closure_remarks],
				target.[reinsurance_claim] = src.[reinsurance_claim],
				target.[broker_refernce] = src.[broker_refernce],
				target.[los_closure_reason] = src.[los_closure_reason],
				target.[los_closure_remarks] = src.[los_closure_remarks],
				target.[sal_closure_reason] = src.[sal_closure_reason],
				target.[sal_closure_remarks] = src.[sal_closure_remarks],
				target.[sub_closure_reason] = src.[sub_closure_reason],
				target.[sub_closure_remarks] = src.[sub_closure_remarks],
				target.[ceding_company_reference] = src.[ceding_company_reference],
				target.[maintenance_period_date] = src.[maintenance_period_date],
				target.[cat_code] = src.[cat_code],
				target.[product_line_code] = src.[product_line_code],
				target.[region_source] = src.[region_source],
				target.[sub_cause_of_loss_code] = src.[sub_cause_of_loss_code],
				target.[sub_cause_of_loss_name] = src.[sub_cause_of_loss_name],
				target.[mom_ireport_ref_no] = src.[mom_ireport_ref_no],
				target.[mom_claim_ref_no] = src.[mom_claim_ref_no],
				target.[ir_route_date] = src.[ir_route_date],
				target.[mom_case_type] = src.[mom_case_type],
				target.[mom_case_status] = src.[mom_case_status],
				target.[mom_accidentloc_code] = src.[mom_accidentloc_code],
				target.[is_doa_correct] = src.[is_doa_correct],
				target.[medical_expense_paid] = src.[medical_expense_paid],
				target.[outpatient_days] = src.[outpatient_days],
				target.[hospitalization_days] = src.[hospitalization_days],
				target.[lightduty_days] = src.[lightduty_days],
				target.[mcwages_paid] = src.[mcwages_paid],
				target.[batch_prt] = src.[batch_prt],
				target.[next_review_date] = src.[next_review_date],
				target.[hospitalised] = src.[hospitalised],
				target.[emp_no] = src.[emp_no],
				target.[tran_date] = src.[tran_date],
				target.[dv_recp_date] = src.[dv_recp_date],
				target.[mom_auto_created] = src.[mom_auto_created],
				target.[new_regime] = src.[new_regime],
				target.[eff_time] = src.[eff_time],
				target.[is_prima_facie_admissibility] = src.[is_prima_facie_admissibility],
				target.[admissibility_reason] = src.[admissibility_reason],
				target.[is_doa_outside_policy] = src.[is_doa_outside_policy],
				target.[is_policy_retrived] = src.[is_policy_retrived],
				target.[is_create_by_modified_dol] = src.[is_create_by_modified_dol],
				target.[ASSUMED_PERCENTAGE] = src.[ASSUMED_PERCENTAGE],
				target.[mom_policy_no] = src.[mom_policy_no]

            OUTPUT $Action Action_Out, src.[case_id],	src.[claim_no],	src.[case_organ_id],	src.[insure_organ_id],	src.[process_organ_id],	src.[policy_no],	src.[insured_name],	src.[loss_cause],	src.[accident_time],	src.[notice_time],	src.[register_time],	src.[caller_name],	src.[caller_type],	src.[caller_phone],	src.[contact_name],	src.[contact_type],	src.[contact_phone],	src.[accident_place],	src.[accident_desc],	src.[case_status],	src.[accident_code],	src.[accident_district],	src.[agent_tel],	src.[police_station],	src.[police_statement_no],	src.[police_statement_date],	src.[police_remark],	src.[dc_flag],	src.[insured_liability],	src.[product_code],	src.[validation_decision],	src.[validation_date],	src.[validation_remark],	src.[ext_claim_no],	src.[fnol_type],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[currency_code],	src.[last_review_date],	src.[accident_country_code],	src.[accident_region_id],	src.[accident_address],	src.[insurance_type],	src.[reporter_email],	src.[date_reported_insured],	src.[claims_made],	src.[owner_id],	src.[reserve_exchange_rate],	src.[review_date],	src.[claim_type],	src.[contact_email],	src.[insured_type],	src.[insured_id],	src.[policy_type_code],	src.[reject_reason],	src.[accident_street],	src.[accident_town],	src.[accident_city],	src.[postal_code],	src.[fraud_status],	src.[police_report],	src.[officer1],	src.[badge1],	src.[officer2],	src.[badge2],	src.[migration_remark],	src.[recover_from],	src.[fp_driver_id],	src.[fp_driver_birth_date],	src.[fp_tel_no],	src.[contact_person_email],	src.[status_change_time],	src.[lead_claim_owner],	src.[closure_reason],	src.[closure_remarks],	src.[reinsurance_claim],	src.[broker_refernce],	src.[los_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_reason],	src.[sal_closure_remarks],	src.[sub_closure_reason],	src.[sub_closure_remarks],	src.[ceding_company_reference],	src.[maintenance_period_date],	src.[cat_code],	src.[product_line_code],	src.[region_source],	src.[sub_cause_of_loss_code],	src.[sub_cause_of_loss_name],	src.[mom_ireport_ref_no],	src.[mom_claim_ref_no],	src.[ir_route_date],	src.[mom_case_type],	src.[mom_case_status],	src.[mom_accidentloc_code],	src.[is_doa_correct],	src.[medical_expense_paid],	src.[outpatient_days],	src.[hospitalization_days],	src.[lightduty_days],	src.[mcwages_paid],	src.[batch_prt],	src.[next_review_date],	src.[hospitalised],	src.[emp_no],	src.[tran_date],	src.[dv_recp_date],	src.[mom_auto_created],	src.[new_regime],	src.[eff_time],	src.[is_prima_facie_admissibility],	src.[admissibility_reason],	src.[is_doa_outside_policy],	src.[is_policy_retrived],	src.[is_create_by_modified_dol],	src.[ASSUMED_PERCENTAGE],	src.[mom_policy_no]
            INTO ##temp_claim_t_clm_case_merge_output;
 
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
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      
