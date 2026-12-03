-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_policy_bridges_by_source


CREATE PROCEDURE [dbo].[usp_load_policy_bridges_by_source]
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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT ,
        @vn_source_key SMALLINT   

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @vn_source_key = source_key
    FROM    INSIGHT.dbo.sources
    WHERE   @ps_source_name = source_name

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime ,
            @v_batch_key = last_processed_event_id ,
            @v_last_processed_event_id = last_processed_event_id
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)
    
    IF ( @v_work_to_do = 1 ) 
        BEGIN

            BEGIN TRY 

                BEGIN TRANSACTION 
	
                MERGE dbo.policy_bridges CM
                    USING 
                        ( SELECT    policy_mapping_key ,
                                    policy_key ,
                                    etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                    CASE WHEN end_day_key IS NULL
                                         THEN '9999-12-31'
                                         ELSE etl.dbo.get_sql_date(end_day_key)
                                    END AS end_datetime ,
                                    start_day_key ,
                                    end_day_key ,
                                    insert_datetime ,
                                    modify_datetime ,
                                    insert_batch_key ,
                                    modify_batch_key
                          FROM      INSIGHT.mapping.policies
                          WHERE     source_key = @vn_source_key
                        ) CS
                    ON ( cm.policy_section_key = 0
                         AND cm.policy_mapping_key = cs.policy_mapping_key
                       )
                    WHEN NOT MATCHED 
                        THEN  
INSERT  (
          policy_mapping_key ,
          policy_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )                VALUES
        ( policy_mapping_key ,
          policy_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )
                    WHEN MATCHED AND ( 1=1 
										--AND cs.modify_batch_key >= @v_batch_key
                                       AND cm.end_day_key IS NULL
                                     )
                        THEN 
UPDATE                   SET
        CM.modify_datetime = CS.modify_datetime ,
        cm.end_datetime = CS.end_datetime ,
        cm.modify_batch_key = cs.modify_batch_key ,
        cm.end_day_key = cs.end_day_key;					
		
                MERGE dbo.policy_bridges CM
                    USING 
                        ( SELECT    policy_mapping_key ,
                                    policy_key ,
                                    policy_section_mapping_key ,
                                    policy_section_key ,
                                    etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                    CASE WHEN end_day_key IS NULL
                                         THEN '9999-12-31'
                                         ELSE etl.dbo.get_sql_date(end_day_key)
                                    END AS end_datetime ,
                                    start_day_key ,
                                    end_day_key ,
                                    insert_datetime ,
                                    modify_datetime ,
                                    insert_batch_key ,
                                    modify_batch_key
                          FROM      INSIGHT.mapping.policy_sections
                          WHERE     source_key = @vn_source_key
                        ) CS
                    ON ( cm.policy_section_detail_key = 0
                         AND cm.policy_section_mapping_key = cs.policy_section_mapping_key
                       )
                    WHEN NOT MATCHED 
                        THEN  
INSERT  (
          policy_mapping_key ,
          policy_key ,
          policy_section_mapping_key ,
          policy_section_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )                VALUES
        ( policy_mapping_key ,
          policy_key ,
          policy_section_mapping_key ,
          policy_section_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )
                    WHEN MATCHED AND ( 1=1 
										--cs.modify_batch_key >= @v_batch_key
                                       AND cm.end_day_key IS NULL
                                     )
                        THEN 
UPDATE                   SET
        CM.modify_datetime = CS.modify_datetime ,
        cm.end_datetime = CS.end_datetime ,
        cm.modify_batch_key = cs.modify_batch_key ,
        cm.end_day_key = cs.end_day_key;							


				
		
                MERGE dbo.policy_bridges CM
                    USING 
                        ( SELECT    policy_mapping_key ,
                                    policy_key ,
                                    policy_section_mapping_key ,
                                    policy_section_key ,
                                    policy_section_detail_mapping_key ,
                                    policy_section_detail_key ,
                                    etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                    CASE WHEN end_day_key IS NULL
                                         THEN '9999-12-31'
                                         ELSE etl.dbo.get_sql_date(end_day_key)
                                    END AS end_datetime ,
                                    start_day_key ,
                                    end_day_key ,
                                    insert_datetime ,
                                    modify_datetime ,
                                    insert_batch_key ,
                                    modify_batch_key
                          FROM      INSIGHT.mapping.policy_section_details
                          WHERE     source_key = @vn_source_key
                        ) CS
                    ON ( cm.coverage_key = 0
                         AND cm.policy_section_detail_mapping_key = cs.policy_section_detail_mapping_key
                       )
                    WHEN NOT MATCHED 
                        THEN  
INSERT  (
          policy_mapping_key ,
          policy_key ,
          policy_section_mapping_key ,
          policy_section_key ,
          policy_section_detail_mapping_key ,
          policy_section_detail_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )                VALUES
        ( policy_mapping_key ,
          policy_key ,
          policy_section_mapping_key ,
          policy_section_key ,
          policy_section_detail_mapping_key ,
          policy_section_detail_key ,
          start_datetime ,
          end_datetime ,
          start_day_key ,
          end_day_key ,
          insert_datetime ,
          modify_datetime ,
          insert_batch_key ,
          modify_batch_key
        )
                    WHEN MATCHED AND ( 1=1 
									   -- AND cs.modify_batch_key >= @v_batch_key
                                       AND cm.end_day_key IS NULL
                                     )
                        THEN 
UPDATE                   SET
        CM.modify_datetime = CS.modify_datetime ,
        cm.end_datetime = CS.end_datetime ,
        cm.modify_batch_key = cs.modify_batch_key ,
        cm.end_day_key = cs.end_day_key;										

/*Gather info for etl_controller*/
			
                SET @v_rows_processed = ROWCOUNT_BIG()
                SELECT  @v_last_processed_event_id = ISNULL(MAX(modify_batch_key),
                                                            0)
                FROM    INSIGHT.dbo.policy_bridges
                SET @v_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @v_max_event_id = @v_last_processed_event_id 
                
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
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading policy_bridges between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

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
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH
        END
    

