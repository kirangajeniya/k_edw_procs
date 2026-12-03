-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_pol_insured


--exec aw_Src.ebao.usp_load_claim_t_clm_pol_insured

CREATE PROCEDURE ebao.usp_load_claim_t_clm_pol_insured

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_pol_insured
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_pol_insured_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_pol_insured_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_pol_insured_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[insured_id] [numeric](19, 0) NOT NULL,
	[policy_id] [numeric](19, 0) NULL,
	[insured_name] [nvarchar](max) NULL,
	[description] [nvarchar](max) NULL,
	[insured_no] [nvarchar](60) NULL,
	[brand] [nvarchar](60) NULL,
	[model] [nvarchar](60) NULL,
	[vin_no] [nvarchar](30) NULL,
	[engine_no] [nvarchar](30) NULL,
	[make_year] [nvarchar](10) NULL,
	[car_owner] [nvarchar](60) NULL,
	[insured_seat_num] [numeric](5, 0) NULL,
	[seat_num] [numeric](5, 0) NULL,
	[drive_area] [nvarchar](max) NULL,
	[new_market_value] [numeric](20, 2) NULL,
	[appoint_driver] [nvarchar](30) NULL,
	[business_flag] [nvarchar](1) NULL,
	[vehicle_type] [nvarchar](10) NULL,
	[make_month] [numeric](5, 0) NULL,
	[parent_insured_id] [numeric](19, 0) NULL,
	[weight] [numeric](12, 2) NULL,
	[vehicle_color] [nvarchar](30) NULL,
	[vehicle_no] [nvarchar](30) NULL,
	[sum_insured] [numeric](20, 2) NULL,
	[deductible_rate] [numeric](5, 4) NULL,
	[deductible_amount] [numeric](22, 4) NULL,
	[insured_category] [numeric](5, 0) NULL,
	[ext_content] [nvarchar](max) NULL,
	[vehicle_usage] [nvarchar](10) NULL,
	[post_code] [nvarchar](10) NULL,
	[country_code] [nvarchar](10) NULL,
	[state] [nvarchar](80) NULL,
	[district] [nvarchar](80) NULL,
	[retroactive_eff_date] [datetime2](6) NULL,
	[retroactive_exp_date] [datetime2](6) NULL,
	[maintain_eff_date] [datetime2](6) NULL,
	[maintain_exp_date] [datetime2](6) NULL,
	[certi_type] [nvarchar](10) NULL,
	[certi_code] [nvarchar](60) NULL,
	[birth_date] [datetime2](6) NULL,
	[occupation] [nvarchar](200) NULL,
	[origin_region] [nvarchar](max) NULL,
	[destination_region] [nvarchar](max) NULL,
	[main_voyage_type] [nvarchar](100) NULL,
	[voyage_no] [nvarchar](30) NULL,
	[departure_date] [datetime2](6) NULL,
	[valuation_type] [nvarchar](100) NULL,
	[vessell_name] [nvarchar](100) NULL,
	[other_model] [nvarchar](60) NULL,
	[reg_no_type] [numeric](10, 0) NULL,
	[new_vehicle_flag] [numeric](1, 0) NULL,
	[car_owner_tel] [nvarchar](30) NULL,
	[bene_id] [numeric](19, 0) NULL,
	[plan_code] [nvarchar](20) NULL,
	[limit_id] [numeric](19, 0) NULL,
	[deductible_id] [numeric](19, 0) NULL,
	[insured_uid] [nvarchar](100) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[driver_info] [nvarchar](max) NULL,
	[address] [nvarchar](20) NULL,
	[business_nature] [nvarchar](max) NULL,
	[contract_title] [nvarchar](max) NULL,
	[person_name] [nvarchar](120) NULL,
	[policy_insured_id] [numeric](20, 0) NULL,
	[registration_no] [NVARCHAR](100) NULL,
	[make] [NVARCHAR](100) NULL,
	[cubic_capacity] [NVARCHAR](100) NULL,
	[body_type] [NVARCHAR](100) NULL,
	[chassis_no] [NVARCHAR](100) NULL,
	[type_of_cover] [NVARCHAR](100) NULL,
	[year_of_manufacture] [NVARCHAR](10) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_pol_insured target
            USING 
            ( SELECT 
				[insured_id],
				[policy_id],
				[insured_name],
				[description],
				[insured_no],
				[brand],
				[model],
				[vin_no],
				[engine_no],
				[make_year],
				[car_owner],
				[insured_seat_num],
				[seat_num],
				[drive_area],
				[new_market_value],
				[appoint_driver],
				[business_flag],
				[vehicle_type],
				[make_month],
				[parent_insured_id],
				[weight],
				[vehicle_color],
				[vehicle_no],
				[sum_insured],
				[deductible_rate],
				[deductible_amount],
				[insured_category],
				[ext_content],
				[vehicle_usage],
				[post_code],
				[country_code],
				[state],
				[district],
				[retroactive_eff_date],
				[retroactive_exp_date],
				[maintain_eff_date],
				[maintain_exp_date],
				[certi_type],
				[certi_code],
				[birth_date],
				[occupation],
				[origin_region],
				[destination_region],
				[main_voyage_type],
				[voyage_no],
				[departure_date],
				[valuation_type],
				[vessell_name],
				[other_model],
				[reg_no_type],
				[new_vehicle_flag],
				[car_owner_tel],
				[bene_id],
				[plan_code],
				[limit_id],
				[deductible_id],
				[insured_uid],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[driver_info],
				[address],
				[business_nature],
				[contract_title],
				[person_name],
				[policy_insured_id],
				[registration_no],
				[make],
				[cubic_capacity],
				[body_type],
				[chassis_no],
				[type_of_cover],
				[year_of_manufacture],
				[region_source]
              FROM aw_stg.ebao.claim_t_clm_pol_insured_Latest
			  --FROM aw_src.ebao.claim_t_clm_pol_insured_Source
            ) src
            ON ( target.[insured_id] = src.[insured_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [insured_id],	[policy_id],	[insured_name],	[description],	[insured_no],	[brand],	[model],	[vin_no],	[engine_no],	[make_year],	[car_owner],	[insured_seat_num],	[seat_num],	[drive_area],	[new_market_value],	[appoint_driver],	[business_flag],	[vehicle_type],	[make_month],	[parent_insured_id],	[weight],	[vehicle_color],	[vehicle_no],	[sum_insured],	[deductible_rate],	[deductible_amount],	[insured_category],	[ext_content],	[vehicle_usage],	[post_code],	[country_code],	[state],	[district],	[retroactive_eff_date],	[retroactive_exp_date],	[maintain_eff_date],	[maintain_exp_date],	[certi_type],	[certi_code],	[birth_date],	[occupation],	[origin_region],	[destination_region],	[main_voyage_type],	[voyage_no],	[departure_date],	[valuation_type],	[vessell_name],	[other_model],	[reg_no_type],	[new_vehicle_flag],	[car_owner_tel],	[bene_id],	[plan_code],	[limit_id],	[deductible_id],	[insured_uid],	[dynamic_fields],	[business_object_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[driver_info],	[address],	[business_nature],	[contract_title],	[person_name],	[policy_insured_id], [registration_no], [make], [cubic_capacity], [body_type], [chassis_no], [type_of_cover], [year_of_manufacture], [region_source]
			        )
             VALUES ( src.[insured_id],	src.[policy_id],	src.[insured_name],	src.[description],	src.[insured_no],	src.[brand],	src.[model],	src.[vin_no],	src.[engine_no],	src.[make_year],	src.[car_owner],	src.[insured_seat_num],	src.[seat_num],	src.[drive_area],	src.[new_market_value],	src.[appoint_driver],	src.[business_flag],	src.[vehicle_type],	src.[make_month],	src.[parent_insured_id],	src.[weight],	src.[vehicle_color],	src.[vehicle_no],	src.[sum_insured],	src.[deductible_rate],	src.[deductible_amount],	src.[insured_category],	src.[ext_content],	src.[vehicle_usage],	src.[post_code],	src.[country_code],	src.[state],	src.[district],	src.[retroactive_eff_date],	src.[retroactive_exp_date],	src.[maintain_eff_date],	src.[maintain_exp_date],	src.[certi_type],	src.[certi_code],	src.[birth_date],	src.[occupation],	src.[origin_region],	src.[destination_region],	src.[main_voyage_type],	src.[voyage_no],	src.[departure_date],	src.[valuation_type],	src.[vessell_name],	src.[other_model],	src.[reg_no_type],	src.[new_vehicle_flag],	src.[car_owner_tel],	src.[bene_id],	src.[plan_code],	src.[limit_id],	src.[deductible_id],	src.[insured_uid],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[driver_info],	src.[address],	src.[business_nature],	src.[contract_title],	src.[person_name],	src.[policy_insured_id], src.[registration_no], src.[make], src.[cubic_capacity], src.[body_type], src.[chassis_no], src.[type_of_cover], src.[year_of_manufacture], src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[insured_id] = src.[insured_id],
				target.[policy_id] = src.[policy_id],
				target.[insured_name] = src.[insured_name],
				target.[description] = src.[description],
				target.[insured_no] = src.[insured_no],
				target.[brand] = src.[brand],
				target.[model] = src.[model],
				target.[vin_no] = src.[vin_no],
				target.[engine_no] = src.[engine_no],
				target.[make_year] = src.[make_year],
				target.[car_owner] = src.[car_owner],
				target.[insured_seat_num] = src.[insured_seat_num],
				target.[seat_num] = src.[seat_num],
				target.[drive_area] = src.[drive_area],
				target.[new_market_value] = src.[new_market_value],
				target.[appoint_driver] = src.[appoint_driver],
				target.[business_flag] = src.[business_flag],
				target.[vehicle_type] = src.[vehicle_type],
				target.[make_month] = src.[make_month],
				target.[parent_insured_id] = src.[parent_insured_id],
				target.[weight] = src.[weight],
				target.[vehicle_color] = src.[vehicle_color],
				target.[vehicle_no] = src.[vehicle_no],
				target.[sum_insured] = src.[sum_insured],
				target.[deductible_rate] = src.[deductible_rate],
				target.[deductible_amount] = src.[deductible_amount],
				target.[insured_category] = src.[insured_category],
				target.[ext_content] = src.[ext_content],
				target.[vehicle_usage] = src.[vehicle_usage],
				target.[post_code] = src.[post_code],
				target.[country_code] = src.[country_code],
				target.[state] = src.[state],
				target.[district] = src.[district],
				target.[retroactive_eff_date] = src.[retroactive_eff_date],
				target.[retroactive_exp_date] = src.[retroactive_exp_date],
				target.[maintain_eff_date] = src.[maintain_eff_date],
				target.[maintain_exp_date] = src.[maintain_exp_date],
				target.[certi_type] = src.[certi_type],
				target.[certi_code] = src.[certi_code],
				target.[birth_date] = src.[birth_date],
				target.[occupation] = src.[occupation],
				target.[origin_region] = src.[origin_region],
				target.[destination_region] = src.[destination_region],
				target.[main_voyage_type] = src.[main_voyage_type],
				target.[voyage_no] = src.[voyage_no],
				target.[departure_date] = src.[departure_date],
				target.[valuation_type] = src.[valuation_type],
				target.[vessell_name] = src.[vessell_name],
				target.[other_model] = src.[other_model],
				target.[reg_no_type] = src.[reg_no_type],
				target.[new_vehicle_flag] = src.[new_vehicle_flag],
				target.[car_owner_tel] = src.[car_owner_tel],
				target.[bene_id] = src.[bene_id],
				target.[plan_code] = src.[plan_code],
				target.[limit_id] = src.[limit_id],
				target.[deductible_id] = src.[deductible_id],
				target.[insured_uid] = src.[insured_uid],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[driver_info] = src.[driver_info],
				target.[address] = src.[address],
				target.[business_nature] = src.[business_nature],
				target.[contract_title] = src.[contract_title],
				target.[person_name] = src.[person_name],
				target.[policy_insured_id] = src.[policy_insured_id],
				target.[registration_no] = src.[registration_no], 
				target.[make] = src.[make],
				target.[cubic_capacity] = src.[cubic_capacity],
				target.[body_type] = src.[body_type],
				target.[chassis_no] = src.[chassis_no],
				target.[type_of_cover] = src.[type_of_cover],
				target.[year_of_manufacture] = src.[year_of_manufacture],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[insured_id],	src.[policy_id],	src.[insured_name],	src.[description],	src.[insured_no],	src.[brand],	src.[model],	src.[vin_no],	src.[engine_no],	src.[make_year],	src.[car_owner],	src.[insured_seat_num],	src.[seat_num],	src.[drive_area],	src.[new_market_value],	src.[appoint_driver],	src.[business_flag],	src.[vehicle_type],	src.[make_month],	src.[parent_insured_id],	src.[weight],	src.[vehicle_color],	src.[vehicle_no],	src.[sum_insured],	src.[deductible_rate],	src.[deductible_amount],	src.[insured_category],	src.[ext_content],	src.[vehicle_usage],	src.[post_code],	src.[country_code],	src.[state],	src.[district],	src.[retroactive_eff_date],	src.[retroactive_exp_date],	src.[maintain_eff_date],	src.[maintain_exp_date],	src.[certi_type],	src.[certi_code],	src.[birth_date],	src.[occupation],	src.[origin_region],	src.[destination_region],	src.[main_voyage_type],	src.[voyage_no],	src.[departure_date],	src.[valuation_type],	src.[vessell_name],	src.[other_model],	src.[reg_no_type],	src.[new_vehicle_flag],	src.[car_owner_tel],	src.[bene_id],	src.[plan_code],	src.[limit_id],	src.[deductible_id],	src.[insured_uid],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[driver_info],	src.[address],	src.[business_nature],	src.[contract_title],	src.[person_name],	src.[policy_insured_id], src.[registration_no], src.[make], src.[cubic_capacity], src.[body_type], src.[chassis_no], src.[type_of_cover], src.[year_of_manufacture],	src.[region_source]
            INTO ##temp_claim_t_clm_pol_insured_merge_output;
 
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
                      
