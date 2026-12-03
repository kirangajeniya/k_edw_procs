-- Database: AW_EDW
-- Schema: dbo
-- Procedure: usp_load_policy_sections_by_source


CREATE PROCEDURE dbo.usp_load_policy_sections_by_source	
    (
      @ps_source_name VARCHAR(10)
    )
AS 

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
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

            MERGE dbo.policy_sections AS dest
                USING 
                    ( SELECT    policy_section_mapping_key ,
                                policy_section_key ,
                                polsec.source_key ,
                                policy_key ,
                                policy_mapping_key ,
                                policy_section_name ,
                                policy_section_reference ,
                                ISNULL(secsta.section_status_key ,-4) AS section_status_key ,
                                is_single_risk ,
                                policy_section_start_date ,
                                start_day_key ,
                                end_day_key ,
                                etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                etl.dbo.get_sql_date(end_day_key) AS end_datetime
                      FROM      mapping.policy_sections polsec
                                LEFT JOIN mapping.section_statuses secsta ON polsec.section_status_mapping_key = secsta.section_status_mapping_key
                      WHERE     polsec.insert_datetime > GETDATE() - 1 OR polsec.modify_datetime > GETDATE() - 1
                    ) AS src
                ON dest.policy_section_mapping_key = src.policy_section_mapping_key
                WHEN NOT MATCHED BY TARGET 
                    THEN INSERT (
                                  policy_section_mapping_key ,
                                  policy_section_key ,
                                  source_key ,
                                  policy_key ,
                                  policy_mapping_key ,
                                  policy_section_name ,
                                  policy_section_reference ,
                                  section_status_key ,
                                  is_single_risk ,
                                  policy_section_start_date ,
                                  start_day_key ,
                                  end_day_key ,
                                  start_datetime ,
                                  end_datetime
			                    )
                         VALUES ( policy_section_mapping_key ,
                                  policy_section_key ,
                                  source_key ,
                                  policy_key ,
                                  policy_mapping_key ,
                                  policy_section_name ,
                                  policy_section_reference ,
                                  section_status_key ,
                                  is_single_risk ,
                                  policy_section_start_date ,
                                  start_day_key ,
                                  end_day_key ,
                                  start_datetime ,
                                  end_datetime
			                    )
                WHEN MATCHED 
                    THEN UPDATE
                         SET    policy_section_key = src.policy_section_key ,
                                policy_section_mapping_key = src.policy_section_mapping_key ,
                                source_key = src.source_key ,
                                policy_key = src.policy_key ,
                                policy_mapping_key = src.policy_mapping_key ,
                                policy_section_name = src.policy_section_name ,
                                policy_section_reference = src.policy_section_reference ,
                                section_status_key = src.section_status_key ,
                                is_single_risk = src.is_single_risk ,
                                start_day_key = src.start_day_key ,
                                end_day_key = src.end_day_key ,
                                start_datetime = src.start_datetime ,
                                end_datetime = src.end_datetime            
				WHEN NOT MATCHED BY SOURCE 
                THEN DELETE;
		       
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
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
            @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading policies between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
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
