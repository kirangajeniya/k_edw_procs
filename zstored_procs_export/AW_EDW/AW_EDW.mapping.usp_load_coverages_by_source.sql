-- Database: AW_EDW
-- Schema: mapping
-- Procedure: usp_load_coverages_by_source


CREATE PROCEDURE mapping.usp_load_coverages_by_source( @ps_source_name VARCHAR(10) ) AS

	/*****************************************************************************
	**		Name:	mapping.usp_load_coverages_by_source
	**		Desc:	Loads the coverages
	**		Views:  
	**			AW_STG.genius.coverage
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/01/2013	Simon Assender	Initial version
	**
	**		Example execution: exec aw_edw.mapping.usp_load_coverages_by_source 'GENIUS'
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        DECLARE @vn_max_key INT , @vn_source_key INT 

        SELECT  @vn_source_key = source_key
        FROM    AW_EDW..sources
        WHERE   source_name = @ps_source_name ;

        SELECT  @vn_max_key = ISNULL(MAX(coverage_key), 0)
	    FROM    mapping.coverages ; 

		INSERT INTO mapping.coverages
		        ( coverage_key ,
		          external_key ,
		          source_key ,
		          policy_key,
				  policy_mapping_key,
				  policy_section_key,
				  policy_section_mapping_key,
				  policy_section_detail_key,
				  policy_section_detail_mapping_key,
		          endorsement_number ,
		          coverage_type_mapping_key ,
		          exchange_rate ,
		          coverage_category ,
		          coverage_start_date_key ,
		          coverage_end_date_key ,
		          limit_amount ,
		          limit_amount_USD ,
		          excess ,
		          excess_USD ,
		          deductible_2 ,
		          deductible_2_USD ,
		          exposure ,
		          exposure_USD ,
		          accounting_currency ,
		          premium ,
		          premium_USD ,
		          start_day_key ,
		          hash_value
		        )
						
		SELECT 
				  coverage_key ,
		          external_key ,
		          source_key ,
		          policy_key,
				  policy_mapping_key,
				  policy_section_key,
				  policy_section_mapping_key,
				  policy_section_detail_key,
				  policy_section_detail_mapping_key,
		          endorsement_number ,
		          coverage_type_mapping_key ,
		          exchange_rate ,
		          coverage_category ,
		          coverage_start_date_key ,
		          coverage_end_date_key ,
		          limit_amount ,
		          limit_amount_USD ,
		          excess ,
		          excess_USD ,
		          deductible_2 ,
		          deductible_2_USD ,
		          exposure ,
		          exposure_USD ,
		          accounting_currency ,
		          premium ,
		          premium_USD ,
		          start_day_key ,
		          hash_value
		FROM (
			MERGE mapping.coverages c
				USING ( 
					SELECT  coverage_key ,
					        external_key ,
					        source_key ,
					        policy_key,
							  policy_mapping_key,
							  policy_section_key,
							  policy_section_mapping_key,
							  policy_section_detail_key,
							  policy_section_detail_mapping_key,
					        endorsement_number ,
					        coverage_type_mapping_key ,
					        exchange_rate ,
					        coverage_category ,
					        coverage_start_date_key ,
					        coverage_end_date_key ,
					        limit_amount ,
					        limit_amount_USD ,
					        excess ,
					        excess_USD ,
					        deductible_2 ,
					        deductible_2_USD ,
					        exposure ,
					        exposure_USD ,
					        accounting_currency ,
						    premium ,
						    premium_USD ,
					        hash_value
					FROM AW_STG.dbo.coverage
					WHERE source_system = @ps_source_name
				) cs
				ON ( 
					c.external_key = cs.external_key
					AND c.source_key = cs.source_key
				)
			WHEN NOT MATCHED 
			THEN INSERT  (
				coverage_key ,
		          external_key ,
		          source_key ,
		          policy_key,
				  policy_mapping_key,
				  policy_section_key,
				  policy_section_mapping_key,
				  policy_section_detail_key,
				  policy_section_detail_mapping_key,
		          endorsement_number ,
		          coverage_type_mapping_key ,
		          exchange_rate ,
		          coverage_category ,
		          coverage_start_date_key ,
		          coverage_end_date_key ,
		          limit_amount ,
		          limit_amount_USD ,
		          excess ,
		          excess_USD ,
		          deductible_2 ,
		          deductible_2_USD ,
		          exposure ,
		          exposure_USD ,
		          accounting_currency ,
		          premium ,
		          premium_USD ,
		          start_day_key ,
		          hash_value
			)           
			VALUES ( 
				  cs.coverage_key + @vn_max_key,
		          cs.external_key ,
		          cs.source_key ,
		          cs.policy_key,
				  cs.policy_mapping_key,
				  cs.policy_section_key,
				  cs.policy_section_mapping_key,
				  cs.policy_section_detail_key,
				  cs.policy_section_detail_mapping_key,
		          cs.endorsement_number ,
		          cs.coverage_type_mapping_key ,
		          cs.exchange_rate ,
		          cs.coverage_category ,
		          cs.coverage_start_date_key ,
		          cs.coverage_end_date_key ,
		          cs.limit_amount ,
		          cs.limit_amount_USD ,
		          cs.excess ,
		          cs.excess_USD ,
		          cs.deductible_2 ,
		          cs.deductible_2_USD ,
		          cs.exposure ,
		          cs.exposure_USD ,
		          cs.accounting_currency ,
		          cs.premium ,
		          cs.premium_USD ,
		          etl.dbo.get_day_key(GETDATE()) , --AS start_day_key 
		          cs.hash_value
			)
			WHEN MATCHED AND c.end_day_key IS NULL 
			    AND ( c.hash_value <> cs.hash_value )
			THEN 
				UPDATE SET 
				    c.end_day_key = etl.dbo.get_day_key(GETDATE()),
				    c.modify_datetime = GETDATE()
			OUTPUT
				$Action Action_Out,
				  INSERTED.coverage_key, 
				  cs.external_key ,
		          cs.source_key ,
		          cs.policy_key,
				  cs.policy_mapping_key,
				  cs.policy_section_key,
				  cs.policy_section_mapping_key,
				  cs.policy_section_detail_key,
				  cs.policy_section_detail_mapping_key,
		          cs.endorsement_number ,
		          cs.coverage_type_mapping_key ,
		          cs.exchange_rate ,
		          cs.coverage_category ,
		          cs.coverage_start_date_key ,
		          cs.coverage_end_date_key ,
		          cs.limit_amount ,
		          cs.limit_amount_USD ,
		          cs.excess ,
		          cs.excess_USD ,
		          cs.deductible_2 ,
		          cs.deductible_2_USD ,
		          cs.exposure ,
		          cs.exposure_USD ,
		          cs.accounting_currency,
		          cs.premium ,
		          cs.premium_USD ,
		          etl.dbo.get_day_key(GETDATE()) AS start_day_key ,
		          cs.hash_value
			) AS MERGE_OUT
		WHERE
			MERGE_OUT.Action_Out = 'UPDATE' ; 
	        
	    /*Gather info for etl_controller*/
			
        SELECT  @v_rows_processed = ROWCOUNT_BIG()
				
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
		SELECT  @v_data_datetime = GETDATE()                                        

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name			
						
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

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name				
           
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

