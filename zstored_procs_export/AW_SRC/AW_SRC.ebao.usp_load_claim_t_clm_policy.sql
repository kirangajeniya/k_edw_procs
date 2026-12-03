-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_policy


--exec aw_Src.ebao.usp_load_claim_t_clm_policy

CREATE PROCEDURE ebao.usp_load_claim_t_clm_policy

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_policy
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_policy_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_policy_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_policy_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[policy_id] [numeric](19, 0) NOT NULL,
	[case_id] [numeric](19, 0) NULL,
	[organ_id] [numeric](19, 0) NULL,
	[policy_no] [nvarchar](60) NULL,
	[product_code] [nvarchar](30) NULL,
	[eff_date] [datetime2](6) NOT NULL,
	[exp_date] [datetime2](6) NOT NULL,
	[premium_is_paid] [nvarchar](1) NULL,
	[reinsurence_no] [nvarchar](60) NULL,
	[category_reins] [nvarchar](60) NULL,
	[premium] [numeric](20, 2) NOT NULL,
	[endo_id] [numeric](19, 0) NULL,
	[policy_remark] [nvarchar](max) NULL,
	[policy_clauses] [nvarchar](max) NULL,
	[policy_desc] [nvarchar](max) NULL,
	[open_policy_info] [nvarchar](max) NULL,
	[certificate_info] [nvarchar](max) NULL,
	[group_flag] [nvarchar](10) NULL,
	[manual_flag] [nvarchar](10) NULL,
	[endo_no] [nvarchar](30) NULL,
	[coin_our_share] [numeric](12, 2) NULL,
	[coin_flag] [nvarchar](1) NULL,
	[coin_leader_flag] [nvarchar](1) NULL,
	[plan_name] [nvarchar](max) NULL,
	[currency_code] [nvarchar](3) NULL,
	[reinsurance_flag] [nvarchar](1) NULL,
	[master_policy_no] [nvarchar](60) NULL,
	[sum_insured] [numeric](20, 2) NULL,
	[deductible_rate] [numeric](5, 4) NULL,
	[deductible_amount] [numeric](22, 4) NULL,
	[ext_content] [nvarchar](max) NULL,
	[confirm_sequence_no] [nvarchar](50) NULL,
	[state_id] [numeric](19, 0) NULL,
	[related_policy_id] [numeric](19, 0) NULL,
	[renewal_times] [numeric](10, 0) NULL,
	[limit_id] [numeric](19, 0) NULL,
	[deductible_id] [numeric](19, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[retroactive_date] [datetime2](6) NULL,
	[complementary_extended_period] [datetime2](6) NULL,
	[supplementary_extended_period] [datetime2](6) NULL,
	[insurance_type] [nvarchar](1) NULL,
	[fixed_exchange_rate] [numeric](12, 6) NULL,
	[claim_made] [nvarchar](4) NULL,
	[extend_reporting_date] [datetime2](6) NULL,
	[maintainance_date] [datetime2](6) NULL,
	[sme_lcr] [nvarchar](10) NULL,
	[settlement_option] [nvarchar](2) NULL,
	[pml] [numeric](10, 9) NULL,
	[broker_id] [nvarchar](60) NULL,
	[broker_name] [nvarchar](60) NULL,
	[ceding_company_name] [nvarchar](60) NULL,
	[ceding_company_id] [nvarchar](60) NULL,
	[direct_or_assumed_indicator] [nvarchar](60) NULL,
	[aw_policy_id] [nvarchar](60) NULL,
	[maintenance_period_date] [datetime2](0) NULL,
	[region_source] [tinyint] NOT NULL,
	[hire_purchase_finance_company] [nvarchar](140) NULL,
	[is_correct_policy_no] [nvarchar](120) NULL,
	[incorrect_policy_reason] [nvarchar](120) NULL,
	[correct_policy_no] [nvarchar](120) NULL,
	[old_regime_claim_allowed] [nvarchar](1) NULL,
	[clm_travel_to_from_work] [nvarchar](120) NULL,
	[clm_old_new_regime] [nvarchar](120) NULL,
	[arise_from_extension] [nvarchar](120) NULL,
	[ext_survey_ref] [nvarchar](120) NULL,
	[solicitor_ref] [nvarchar](120) NULL,
	[date_sol_appointed] [nvarchar](120) NULL,
	[date_finalised] [nvarchar](120) NULL,
	[non_report_injuries] [nvarchar](120) NULL,
	[loss_time] [datetime2](0) NULL,
	[eff_time] [datetime2](0) NULL,
	[new_regime_allowed] [nvarchar](1) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_policy target
            USING 
            ( SELECT 
				[policy_id],
				[case_id],
				[organ_id],
				[policy_no],
				[product_code],
				[eff_date],
				[exp_date],
				[premium_is_paid],
				[reinsurence_no],
				[category_reins],
				[premium],
				[endo_id],
				[policy_remark],
				[policy_clauses],
				[policy_desc],
				[open_policy_info],
				[certificate_info],
				[group_flag],
				[manual_flag],
				[endo_no],
				[coin_our_share],
				[coin_flag],
				[coin_leader_flag],
				[plan_name],
				[currency_code],
				[reinsurance_flag],
				[master_policy_no],
				[sum_insured],
				[deductible_rate],
				[deductible_amount],
				[ext_content],
				[confirm_sequence_no],
				[state_id],
				[related_policy_id],
				[renewal_times],
				[limit_id],
				[deductible_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[dynamic_fields],
				[business_object_id],
				[retroactive_date],
				[complementary_extended_period],
				[supplementary_extended_period],
				[insurance_type],
				[fixed_exchange_rate],
				[claim_made],
				[extend_reporting_date],
				[maintainance_date],
				[sme_lcr],
				[settlement_option],
				[pml],
				[broker_id],
				[broker_name],
				[ceding_company_name],
				[ceding_company_id],
				[direct_or_assumed_indicator],
				[aw_policy_id],
				[maintenance_period_date],
				[region_source],
				[hire_purchase_finance_company],
				[is_correct_policy_no],
				[incorrect_policy_reason],
				[correct_policy_no],
				[old_regime_claim_allowed],
				[clm_travel_to_from_work],
				[clm_old_new_regime],
				[arise_from_extension],
				[ext_survey_ref],
				[solicitor_ref],
				[date_sol_appointed],
				[date_finalised],
				[non_report_injuries],
				[loss_time],
				[eff_time],
				[new_regime_allowed]

              FROM aw_stg.ebao.claim_t_clm_policy_Latest
			  --FROM aw_src.ebao.claim_t_clm_policy_Source
            ) src
            ON ( target.[policy_id] = src.[policy_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [policy_id],	[case_id],	[organ_id],	[policy_no],	[product_code],	[eff_date],	[exp_date],	[premium_is_paid],	[reinsurence_no],	[category_reins],	[premium],	[endo_id],	[policy_remark],	[policy_clauses],	[policy_desc],	[open_policy_info],	[certificate_info],	[group_flag],	[manual_flag],	[endo_no],	[coin_our_share],	[coin_flag],	[coin_leader_flag],	[plan_name],	[currency_code],	[reinsurance_flag],	[master_policy_no],	[sum_insured],	[deductible_rate],	[deductible_amount],	[ext_content],	[confirm_sequence_no],	[state_id],	[related_policy_id],	[renewal_times],	[limit_id],	[deductible_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[dynamic_fields],	[business_object_id],	[retroactive_date],	[complementary_extended_period],	[supplementary_extended_period],	[insurance_type],	[fixed_exchange_rate],	[claim_made],	[extend_reporting_date],	[maintainance_date],	[sme_lcr],	[settlement_option],	[pml],	[broker_id],	[broker_name],	[ceding_company_name],	[ceding_company_id],	[direct_or_assumed_indicator],	[aw_policy_id],	[maintenance_period_date],	[region_source],	[hire_purchase_finance_company],	[is_correct_policy_no],	[incorrect_policy_reason],	[correct_policy_no],	[old_regime_claim_allowed],	[clm_travel_to_from_work],	[clm_old_new_regime],	[arise_from_extension],	[ext_survey_ref],	[solicitor_ref],	[date_sol_appointed],	[date_finalised],	[non_report_injuries],	[loss_time],	[eff_time],	[new_regime_allowed]
			        )
             VALUES ( src.[policy_id],	src.[case_id],	src.[organ_id],	src.[policy_no],	src.[product_code],	src.[eff_date],	src.[exp_date],	src.[premium_is_paid],	src.[reinsurence_no],	src.[category_reins],	src.[premium],	src.[endo_id],	src.[policy_remark],	src.[policy_clauses],	src.[policy_desc],	src.[open_policy_info],	src.[certificate_info],	src.[group_flag],	src.[manual_flag],	src.[endo_no],	src.[coin_our_share],	src.[coin_flag],	src.[coin_leader_flag],	src.[plan_name],	src.[currency_code],	src.[reinsurance_flag],	src.[master_policy_no],	src.[sum_insured],	src.[deductible_rate],	src.[deductible_amount],	src.[ext_content],	src.[confirm_sequence_no],	src.[state_id],	src.[related_policy_id],	src.[renewal_times],	src.[limit_id],	src.[deductible_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[dynamic_fields],	src.[business_object_id],	src.[retroactive_date],	src.[complementary_extended_period],	src.[supplementary_extended_period],	src.[insurance_type],	src.[fixed_exchange_rate],	src.[claim_made],	src.[extend_reporting_date],	src.[maintainance_date],	src.[sme_lcr],	src.[settlement_option],	src.[pml],	src.[broker_id],	src.[broker_name],	src.[ceding_company_name],	src.[ceding_company_id],	src.[direct_or_assumed_indicator],	src.[aw_policy_id],	src.[maintenance_period_date],	src.[region_source],	src.[hire_purchase_finance_company],	src.[is_correct_policy_no],	src.[incorrect_policy_reason],	src.[correct_policy_no],	src.[old_regime_claim_allowed],	src.[clm_travel_to_from_work],	src.[clm_old_new_regime],	src.[arise_from_extension],	src.[ext_survey_ref],	src.[solicitor_ref],	src.[date_sol_appointed],	src.[date_finalised],	src.[non_report_injuries],	src.[loss_time],	src.[eff_time],	src.[new_regime_allowed]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[policy_id] = src.[policy_id],
				target.[case_id] = src.[case_id],
				target.[organ_id] = src.[organ_id],
				target.[policy_no] = src.[policy_no],
				target.[product_code] = src.[product_code],
				target.[eff_date] = src.[eff_date],
				target.[exp_date] = src.[exp_date],
				target.[premium_is_paid] = src.[premium_is_paid],
				target.[reinsurence_no] = src.[reinsurence_no],
				target.[category_reins] = src.[category_reins],
				target.[premium] = src.[premium],
				target.[endo_id] = src.[endo_id],
				target.[policy_remark] = src.[policy_remark],
				target.[policy_clauses] = src.[policy_clauses],
				target.[policy_desc] = src.[policy_desc],
				target.[open_policy_info] = src.[open_policy_info],
				target.[certificate_info] = src.[certificate_info],
				target.[group_flag] = src.[group_flag],
				target.[manual_flag] = src.[manual_flag],
				target.[endo_no] = src.[endo_no],
				target.[coin_our_share] = src.[coin_our_share],
				target.[coin_flag] = src.[coin_flag],
				target.[coin_leader_flag] = src.[coin_leader_flag],
				target.[plan_name] = src.[plan_name],
				target.[currency_code] = src.[currency_code],
				target.[reinsurance_flag] = src.[reinsurance_flag],
				target.[master_policy_no] = src.[master_policy_no],
				target.[sum_insured] = src.[sum_insured],
				target.[deductible_rate] = src.[deductible_rate],
				target.[deductible_amount] = src.[deductible_amount],
				target.[ext_content] = src.[ext_content],
				target.[confirm_sequence_no] = src.[confirm_sequence_no],
				target.[state_id] = src.[state_id],
				target.[related_policy_id] = src.[related_policy_id],
				target.[renewal_times] = src.[renewal_times],
				target.[limit_id] = src.[limit_id],
				target.[deductible_id] = src.[deductible_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[retroactive_date] = src.[retroactive_date],
				target.[complementary_extended_period] = src.[complementary_extended_period],
				target.[supplementary_extended_period] = src.[supplementary_extended_period],
				target.[insurance_type] = src.[insurance_type],
				target.[fixed_exchange_rate] = src.[fixed_exchange_rate],
				target.[claim_made] = src.[claim_made],
				target.[extend_reporting_date] = src.[extend_reporting_date],
				target.[maintainance_date] = src.[maintainance_date],
				target.[sme_lcr] = src.[sme_lcr],
				target.[settlement_option] = src.[settlement_option],
				target.[pml] = src.[pml],
				target.[broker_id] = src.[broker_id],
				target.[broker_name] = src.[broker_name],
				target.[ceding_company_name] = src.[ceding_company_name],
				target.[ceding_company_id] = src.[ceding_company_id],
				target.[direct_or_assumed_indicator] = src.[direct_or_assumed_indicator],
				target.[aw_policy_id] = src.[aw_policy_id],
				target.[maintenance_period_date] = src.[maintenance_period_date],
				target.[region_source] = src.[region_source],
				target.[hire_purchase_finance_company] = src.[hire_purchase_finance_company],
				target.[is_correct_policy_no] = src.[is_correct_policy_no],
				target.[incorrect_policy_reason] = src.[incorrect_policy_reason],
				target.[correct_policy_no] = src.[correct_policy_no],
				target.[old_regime_claim_allowed] = src.[old_regime_claim_allowed],
				target.[clm_travel_to_from_work] = src.[clm_travel_to_from_work],
				target.[clm_old_new_regime] = src.[clm_old_new_regime],
				target.[arise_from_extension] = src.[arise_from_extension],
				target.[ext_survey_ref] = src.[ext_survey_ref],
				target.[solicitor_ref] = src.[solicitor_ref],
				target.[date_sol_appointed] = src.[date_sol_appointed],
				target.[date_finalised] = src.[date_finalised],
				target.[non_report_injuries] = src.[non_report_injuries],
				target.[loss_time] = src.[loss_time],
				target.[eff_time] = src.[eff_time],
				target.[new_regime_allowed] = src.[new_regime_allowed]

            OUTPUT $Action Action_Out, src.[policy_id],	src.[case_id],	src.[organ_id],	src.[policy_no],	src.[product_code],	src.[eff_date],	src.[exp_date],	src.[premium_is_paid],	src.[reinsurence_no],	src.[category_reins],	src.[premium],	src.[endo_id],	src.[policy_remark],	src.[policy_clauses],	src.[policy_desc],	src.[open_policy_info],	src.[certificate_info],	src.[group_flag],	src.[manual_flag],	src.[endo_no],	src.[coin_our_share],	src.[coin_flag],	src.[coin_leader_flag],	src.[plan_name],	src.[currency_code],	src.[reinsurance_flag],	src.[master_policy_no],	src.[sum_insured],	src.[deductible_rate],	src.[deductible_amount],	src.[ext_content],	src.[confirm_sequence_no],	src.[state_id],	src.[related_policy_id],	src.[renewal_times],	src.[limit_id],	src.[deductible_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[dynamic_fields],	src.[business_object_id],	src.[retroactive_date],	src.[complementary_extended_period],	src.[supplementary_extended_period],	src.[insurance_type],	src.[fixed_exchange_rate],	src.[claim_made],	src.[extend_reporting_date],	src.[maintainance_date],	src.[sme_lcr],	src.[settlement_option],	src.[pml],	src.[broker_id],	src.[broker_name],	src.[ceding_company_name],	src.[ceding_company_id],	src.[direct_or_assumed_indicator],	src.[aw_policy_id],	src.[maintenance_period_date],	src.[region_source],	src.[hire_purchase_finance_company],	src.[is_correct_policy_no],	src.[incorrect_policy_reason],	src.[correct_policy_no],	src.[old_regime_claim_allowed],	src.[clm_travel_to_from_work],	src.[clm_old_new_regime],	src.[arise_from_extension],	src.[ext_survey_ref],	src.[solicitor_ref],	src.[date_sol_appointed],	src.[date_finalised],	src.[non_report_injuries],	src.[loss_time],	src.[eff_time],	src.[new_regime_allowed]
            INTO ##temp_claim_t_clm_policy_merge_output;
 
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
                      
