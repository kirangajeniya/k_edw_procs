-- Database: AW_EDW
-- Schema: mapping
-- Procedure: usp_load_genius_raw_underwriting_transactions


CREATE PROCEDURE mapping.usp_load_genius_raw_underwriting_transactions
    
AS /*****************************************************************************
	**		Name:	mapping.usp_load_genius_raw_underwriting_transactions
	**		Desc:	load raw genius UW transactions into mapping table
	**		Tables:  
	**			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/09/2012	Simon Assender	Initial Version
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        
        @ps_source_name VARCHAR(10)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP
    
    SET @ps_source_name = 'GENIUS'

    BEGIN TRY 
    
    BEGIN TRANSACTION 
	
    DECLARE @vn_max_key INT ,
        @vn_source_key INT 
    
    SELECT  @vn_max_key = ISNULL(MAX(genius_raw_underwriting_transaction_mapping_key), 0)
                FROM    mapping.genius_raw_underwriting_transactions ;
    
    MERGE mapping.genius_raw_underwriting_transactions mraw
		USING
			(SELECT genius_raw_underwriting_transaction_mapping_key ,
			        external_key ,
			        audit_number , 
			        transaction_day_key ,
			        accounting_period_key ,
			        policy_mapping_key ,
			        policy_section_mapping_key ,
			        policy_section_detail_mapping_key ,
			        coverage_mapping_key ,
			        transaction_amount ,
			        0 AS estimated_transaction_amount ,
			        iso_currency_key ,
			        exchange_rate ,
			        is_actual ,
			        transaction_type_mapping_key ,
			        signed_line_percentage ,
			        estimated_signed_line_percentage ,
			        -2 AS section_status_mapping_key ,
			        transaction_type_group ,
			        0 AS include_in_RS , 
			        allocation_status ,
			        participant_code ,
			        participant_share_percentage_of_ceded_premium ,
					ceded_calculated_percentage ,
			        ceded_breakdown_flag , 
			        ceded_breakdown_transaction_type_mapping_key ,
			        ceded_transaction_link ,
			        hash_value
			        FROM aw_stg.genius.stage_underwriting_transactions
			  ) stg_uw
			  
			  ON mraw.external_key = stg_uw.external_key
    WHEN NOT MATCHED
		THEN 
			INSERT (genius_raw_underwriting_transaction_mapping_key ,
					transaction_day_key ,
					accounting_period_key ,
					external_key ,
					audit_number ,
					--deduction_external_key ,
					policy_mapping_key ,
					policy_section_mapping_key ,
					policy_section_detail_mapping_key ,
					coverage_mapping_key ,
					transaction_amount ,
					estimated_transaction_amount ,
					iso_currency_key ,
					exchange_rate ,
					is_actual ,
					transaction_type_mapping_key ,
					signed_line_percentage ,
					estimated_signed_line_percentage ,
					section_status_key ,
					transaction_type_group ,
					include_in_rs ,
					allocation_status ,
					participant_code ,
					participant_share_percentage_of_ceded_premium ,
					ceded_calculated_percentage ,
					ceded_breakdown_flag , 
			        ceded_breakdown_transaction_type_mapping_key ,
			        ceded_transaction_link , 
					insert_datetime ,
					hash_value)
					
					VALUES
					(stg_uw.genius_raw_underwriting_transaction_mapping_key + @vn_max_key,
					 stg_uw.transaction_day_key ,
						stg_uw.accounting_period_key ,
						stg_uw.external_key ,
						stg_uw.audit_number ,
						--stg_uw.deduction_external_key ,
						stg_uw.policy_mapping_key ,
						stg_uw.policy_section_mapping_key ,
						stg_uw.policy_section_detail_mapping_key ,
						stg_uw.coverage_mapping_key ,
						stg_uw.transaction_amount ,
						stg_uw.estimated_transaction_amount ,
						stg_uw.iso_currency_key ,
						stg_uw.exchange_rate ,
						stg_uw.is_actual ,
						stg_uw.transaction_type_mapping_key ,
						stg_uw.signed_line_percentage ,
						stg_uw.estimated_signed_line_percentage ,
						stg_uw.section_status_mapping_key ,
						stg_uw.transaction_type_group ,
						stg_uw.include_in_rs ,
						stg_uw.allocation_status , 
						stg_uw.participant_code ,
						stg_uw.participant_share_percentage_of_ceded_premium ,
						stg_uw.ceded_calculated_percentage ,
						stg_uw.ceded_breakdown_flag , 
						stg_uw.ceded_breakdown_transaction_type_mapping_key ,
						stg_uw.ceded_transaction_link ,
						GETDATE(),
						stg_uw.hash_value
						)						
		WHEN MATCHED AND mraw.hash_value <> stg_uw.hash_value
			THEN 
				UPDATE SET
					mraw.allocation_status = stg_uw.allocation_status ,
					mraw.modify_datetime = GETDATE() ,
					mraw.hash_value = stg_uw.hash_value
					
					;
    						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
        SELECT  @v_data_datetime = GETDATE()                                        

		/*Update etl_controller:*/
  /*                     
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name										
	*/					
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/
/*
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name		
  */                      
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

