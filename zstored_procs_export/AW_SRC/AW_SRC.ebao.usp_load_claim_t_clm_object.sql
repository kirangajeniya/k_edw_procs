-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_object


--exec aw_Src.ebao.usp_load_claim_t_clm_object

CREATE PROCEDURE ebao.usp_load_claim_t_clm_object

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_object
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_object_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_object_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_object_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[object_id] [numeric](19, 0) NOT NULL,
	[case_id] [numeric](19, 0) NOT NULL,
	[claimant_id] [numeric](19, 0) NULL,
	[claimant_name] [nvarchar](max) NULL,
	[driver_id] [numeric](19, 0) NULL,
	[subclaim_type] [nvarchar](30) NULL,
	[risk_name] [nvarchar](max) NULL,
	[insured_id] [numeric](19, 0) NULL,
	[damage_severity] [nvarchar](10) NULL,
	[damage_type] [nvarchar](30) NULL,
	[object_place] [nvarchar](max) NULL,
	[damage_desc] [nvarchar](max) NULL,
	[driver_is_insured] [nvarchar](10) NULL,
	[is_subrogation] [nvarchar](10) NULL,
	[is_salvage] [nvarchar](10) NULL,
	[status_code] [nvarchar](10) NULL,
	[appraisal_user] [numeric](19, 0) NULL,
	[appraisal_date] [datetime2](6) NULL,
	[appraisal_approver] [numeric](19, 0) NULL,
	[appraisal_approve_date] [datetime2](6) NULL,
	[last_doc_flag] [nvarchar](1) NULL,
	[received_date] [datetime2](6) NULL,
	[workshop_id] [numeric](19, 0) NULL,
	[placetogo_type] [nvarchar](10) NULL,
	[fraud_score] [numeric](6, 0) NULL,
	[seq_no] [nvarchar](10) NULL,
	[total_loss_flag] [nvarchar](1) NULL,
	[loss_status] [nvarchar](60) NULL,
	[salvage_status] [nvarchar](60) NULL,
	[subrogation_status] [nvarchar](60) NULL,
	[car_owner_id] [numeric](19, 0) NULL,
	[owner_id] [numeric](19, 0) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[litigation_flag] [nvarchar](1) NULL,
	[owner_assign_by] [numeric](19, 0) NULL,
	[owner_assign_date] [datetime2](6) NULL,
	[estimated_loss_amount] [numeric](20, 2) NULL,
	[estimated_loss_currency] [nvarchar](3) NULL,
	[rental_car_service_status] [nvarchar](10) NULL,
	[rental_car_company] [nvarchar](100) NULL,
	[car_rental_town] [nvarchar](100) NULL,
	[daily_rental_fee] [numeric](10, 2) NULL,
	[rental_period] [numeric](10, 0) NULL,
	[total_rental_fee] [numeric](20, 2) NULL,
	[company_care] [nvarchar](20) NULL,
	[care_provider] [nvarchar](20) NULL,
	[care_call_date] [datetime2](6) NULL,
	[care_service_date] [datetime2](6) NULL,
	[care_operator] [nvarchar](max) NULL,
	[insurance_company] [nvarchar](20) NULL,
	[remark] [nvarchar](max) NULL,
	[driver_remark] [nvarchar](max) NULL,
	[tp_driver_id] [numeric](19, 0) NULL,
	[tp_driver_birth_date] [datetime2](6) NULL,
	[tp_plate_no] [nvarchar](20) NULL,
	[tp_tel_no] [nvarchar](20) NULL,
	[status_change_time] [datetime2](0) NULL,
	[insured_id_one] [numeric](19, 0) NULL,
	[insured_id_two] [numeric](19, 0) NULL,
	[severity_code] [nvarchar](100) NULL,
	[closure_reason] [nvarchar](max) NULL,
	[closure_remarks] [nvarchar](max) NULL,
	[los_closure_reason] [nvarchar](max) NULL,
	[los_closure_remarks] [nvarchar](max) NULL,
	[sal_closure_reason] [nvarchar](max) NULL,
	[sal_closure_remarks] [nvarchar](max) NULL,
	[sub_closure_reason] [nvarchar](max) NULL,
	[sub_closure_remarks] [nvarchar](max) NULL,
	[business_class] [nvarchar](100) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_object target
            USING 
            ( SELECT 
				[object_id],
				[case_id],
				[claimant_id],
				[claimant_name],
				[driver_id],
				[subclaim_type],
				[risk_name],
				[insured_id],
				[damage_severity],
				[damage_type],
				[object_place],
				[damage_desc],
				[driver_is_insured],
				[is_subrogation],
				[is_salvage],
				[status_code],
				[appraisal_user],
				[appraisal_date],
				[appraisal_approver],
				[appraisal_approve_date],
				[last_doc_flag],
				[received_date],
				[workshop_id],
				[placetogo_type],
				[fraud_score],
				[seq_no],
				[total_loss_flag],
				[loss_status],
				[salvage_status],
				[subrogation_status],
				[car_owner_id],
				[owner_id],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[litigation_flag],
				[owner_assign_by],
				[owner_assign_date],
				[estimated_loss_amount],
				[estimated_loss_currency],
				[rental_car_service_status],
				[rental_car_company],
				[car_rental_town],
				[daily_rental_fee],
				[rental_period],
				[total_rental_fee],
				[company_care],
				[care_provider],
				[care_call_date],
				[care_service_date],
				[care_operator],
				[insurance_company],
				[remark],
				[driver_remark],
				[tp_driver_id],
				[tp_driver_birth_date],
				[tp_plate_no],
				[tp_tel_no],
				[status_change_time],
				[insured_id_one],
				[insured_id_two],
				[severity_code],
				[closure_reason],
				[closure_remarks],
				[los_closure_reason],
				[los_closure_remarks],
				[sal_closure_reason],
				[sal_closure_remarks],
				[sub_closure_reason],
				[sub_closure_remarks],
				[business_class],
				[region_source]
              FROM aw_stg.ebao.claim_t_clm_object_Latest
			  --FROM aw_src.ebao.claim_t_clm_object_Source
            ) src
            ON ( target.[object_id] = src.[object_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [object_id],	[case_id],	[claimant_id],	[claimant_name],	[driver_id],	[subclaim_type],	[risk_name],	[insured_id],	[damage_severity],	[damage_type],	[object_place],	[damage_desc],	[driver_is_insured],	[is_subrogation],	[is_salvage],	[status_code],	[appraisal_user],	[appraisal_date],	[appraisal_approver],	[appraisal_approve_date],	[last_doc_flag],	[received_date],	[workshop_id],	[placetogo_type],	[fraud_score],	[seq_no],	[total_loss_flag],	[loss_status],	[salvage_status],	[subrogation_status],	[car_owner_id],	[owner_id],	[dynamic_fields],	[business_object_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[litigation_flag],	[owner_assign_by],	[owner_assign_date],	[estimated_loss_amount],	[estimated_loss_currency],	[rental_car_service_status],	[rental_car_company],	[car_rental_town],	[daily_rental_fee],	[rental_period],	[total_rental_fee],	[company_care],	[care_provider],	[care_call_date],	[care_service_date],	[care_operator],	[insurance_company],	[remark],	[driver_remark],	[tp_driver_id],	[tp_driver_birth_date],	[tp_plate_no],	[tp_tel_no],	[status_change_time],	[insured_id_one],	[insured_id_two],	[severity_code],	[closure_reason],	[closure_remarks],	[los_closure_reason],	[los_closure_remarks],	[sal_closure_reason],	[sal_closure_remarks],	[sub_closure_reason],	[sub_closure_remarks],	[business_class],	[region_source]
			        )
             VALUES ( src.[object_id],	src.[case_id],	src.[claimant_id],	src.[claimant_name],	src.[driver_id],	src.[subclaim_type],	src.[risk_name],	src.[insured_id],	src.[damage_severity],	src.[damage_type],	src.[object_place],	src.[damage_desc],	src.[driver_is_insured],	src.[is_subrogation],	src.[is_salvage],	src.[status_code],	src.[appraisal_user],	src.[appraisal_date],	src.[appraisal_approver],	src.[appraisal_approve_date],	src.[last_doc_flag],	src.[received_date],	src.[workshop_id],	src.[placetogo_type],	src.[fraud_score],	src.[seq_no],	src.[total_loss_flag],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[car_owner_id],	src.[owner_id],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[litigation_flag],	src.[owner_assign_by],	src.[owner_assign_date],	src.[estimated_loss_amount],	src.[estimated_loss_currency],	src.[rental_car_service_status],	src.[rental_car_company],	src.[car_rental_town],	src.[daily_rental_fee],	src.[rental_period],	src.[total_rental_fee],	src.[company_care],	src.[care_provider],	src.[care_call_date],	src.[care_service_date],	src.[care_operator],	src.[insurance_company],	src.[remark],	src.[driver_remark],	src.[tp_driver_id],	src.[tp_driver_birth_date],	src.[tp_plate_no],	src.[tp_tel_no],	src.[status_change_time],	src.[insured_id_one],	src.[insured_id_two],	src.[severity_code],	src.[closure_reason],	src.[closure_remarks],	src.[los_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_reason],	src.[sal_closure_remarks],	src.[sub_closure_reason],	src.[sub_closure_remarks],	src.[business_class],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[object_id] = src.[object_id],
				target.[case_id] = src.[case_id],
				target.[claimant_id] = src.[claimant_id],
				target.[claimant_name] = src.[claimant_name],
				target.[driver_id] = src.[driver_id],
				target.[subclaim_type] = src.[subclaim_type],
				target.[risk_name] = src.[risk_name],
				target.[insured_id] = src.[insured_id],
				target.[damage_severity] = src.[damage_severity],
				target.[damage_type] = src.[damage_type],
				target.[object_place] = src.[object_place],
				target.[damage_desc] = src.[damage_desc],
				target.[driver_is_insured] = src.[driver_is_insured],
				target.[is_subrogation] = src.[is_subrogation],
				target.[is_salvage] = src.[is_salvage],
				target.[status_code] = src.[status_code],
				target.[appraisal_user] = src.[appraisal_user],
				target.[appraisal_date] = src.[appraisal_date],
				target.[appraisal_approver] = src.[appraisal_approver],
				target.[appraisal_approve_date] = src.[appraisal_approve_date],
				target.[last_doc_flag] = src.[last_doc_flag],
				target.[received_date] = src.[received_date],
				target.[workshop_id] = src.[workshop_id],
				target.[placetogo_type] = src.[placetogo_type],
				target.[fraud_score] = src.[fraud_score],
				target.[seq_no] = src.[seq_no],
				target.[total_loss_flag] = src.[total_loss_flag],
				target.[loss_status] = src.[loss_status],
				target.[salvage_status] = src.[salvage_status],
				target.[subrogation_status] = src.[subrogation_status],
				target.[car_owner_id] = src.[car_owner_id],
				target.[owner_id] = src.[owner_id],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[litigation_flag] = src.[litigation_flag],
				target.[owner_assign_by] = src.[owner_assign_by],
				target.[owner_assign_date] = src.[owner_assign_date],
				target.[estimated_loss_amount] = src.[estimated_loss_amount],
				target.[estimated_loss_currency] = src.[estimated_loss_currency],
				target.[rental_car_service_status] = src.[rental_car_service_status],
				target.[rental_car_company] = src.[rental_car_company],
				target.[car_rental_town] = src.[car_rental_town],
				target.[daily_rental_fee] = src.[daily_rental_fee],
				target.[rental_period] = src.[rental_period],
				target.[total_rental_fee] = src.[total_rental_fee],
				target.[company_care] = src.[company_care],
				target.[care_provider] = src.[care_provider],
				target.[care_call_date] = src.[care_call_date],
				target.[care_service_date] = src.[care_service_date],
				target.[care_operator] = src.[care_operator],
				target.[insurance_company] = src.[insurance_company],
				target.[remark] = src.[remark],
				target.[driver_remark] = src.[driver_remark],
				target.[tp_driver_id] = src.[tp_driver_id],
				target.[tp_driver_birth_date] = src.[tp_driver_birth_date],
				target.[tp_plate_no] = src.[tp_plate_no],
				target.[tp_tel_no] = src.[tp_tel_no],
				target.[status_change_time] = src.[status_change_time],
				target.[insured_id_one] = src.[insured_id_one],
				target.[insured_id_two] = src.[insured_id_two],
				target.[severity_code] = src.[severity_code],
				target.[closure_reason] = src.[closure_reason],
				target.[closure_remarks] = src.[closure_remarks],
				target.[los_closure_reason] = src.[los_closure_reason],
				target.[los_closure_remarks] = src.[los_closure_remarks],
				target.[sal_closure_reason] = src.[sal_closure_reason],
				target.[sal_closure_remarks] = src.[sal_closure_remarks],
				target.[sub_closure_reason] = src.[sub_closure_reason],
				target.[sub_closure_remarks] = src.[sub_closure_remarks],
				target.[business_class] = src.[business_class],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[object_id],	src.[case_id],	src.[claimant_id],	src.[claimant_name],	src.[driver_id],	src.[subclaim_type],	src.[risk_name],	src.[insured_id],	src.[damage_severity],	src.[damage_type],	src.[object_place],	src.[damage_desc],	src.[driver_is_insured],	src.[is_subrogation],	src.[is_salvage],	src.[status_code],	src.[appraisal_user],	src.[appraisal_date],	src.[appraisal_approver],	src.[appraisal_approve_date],	src.[last_doc_flag],	src.[received_date],	src.[workshop_id],	src.[placetogo_type],	src.[fraud_score],	src.[seq_no],	src.[total_loss_flag],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[car_owner_id],	src.[owner_id],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[litigation_flag],	src.[owner_assign_by],	src.[owner_assign_date],	src.[estimated_loss_amount],	src.[estimated_loss_currency],	src.[rental_car_service_status],	src.[rental_car_company],	src.[car_rental_town],	src.[daily_rental_fee],	src.[rental_period],	src.[total_rental_fee],	src.[company_care],	src.[care_provider],	src.[care_call_date],	src.[care_service_date],	src.[care_operator],	src.[insurance_company],	src.[remark],	src.[driver_remark],	src.[tp_driver_id],	src.[tp_driver_birth_date],	src.[tp_plate_no],	src.[tp_tel_no],	src.[status_change_time],	src.[insured_id_one],	src.[insured_id_two],	src.[severity_code],	src.[closure_reason],	src.[closure_remarks],	src.[los_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_reason],	src.[sal_closure_remarks],	src.[sub_closure_reason],	src.[sub_closure_remarks],	src.[business_class],	src.[region_source]
            INTO ##temp_claim_t_clm_object_merge_output;
 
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
                      
