-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_claims_by_source


CREATE PROCEDURE dbo.usp_load_claims_by_source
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
        @v_source_key INT

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT

    IF ( @v_work_to_do = 1 )
        BEGIN
	
            BEGIN TRY 

                BEGIN TRANSACTION 		
				
                DECLARE @vn_max_key INT ,
                    @vn_source_key INT 

                SELECT  @vn_source_key = source_key
                FROM    INSIGHT..sources
                WHERE   source_name = @ps_source_name;
        
                DECLARE @rowcounts TABLE
                    (
                      mergeAction NVARCHAR(10)
                    );

                DECLARE @insertCount INT ,
                    @updateCount INT ,
                    @deleteCount INT;

                MERGE dbo.claims AS dest
                USING
                    ( SELECT    claim_mapping_key ,
                                claim_key ,
                                c.source_key ,
                                0 AS claim_section_key ,
                                0 AS claim_section_mapping_key ,
                                policy_key ,
                                policy_mapping_key ,
                                ISNULL(policy_section_key, 0) AS policy_section_key ,
                                ISNULL(policy_section_mapping_key, 0) AS policy_section_mapping_key ,
                                ISNULL(policy_section_detail_key, 0) AS policy_section_detail_key ,
                                ISNULL(policy_section_detail_mapping_key, 0) AS policy_section_detail_mapping_key ,
                                coverage_key ,
                                coverage_mapping_key ,
                                claim_reference ,
                                loss_description ,
                                ISNULL(date_of_loss,
                                       CONVERT(DATETIME, '1900-01-01')) AS date_of_loss ,
                                advised_date ,
                                ISNULL(closed_date,
                                       CONVERT(DATETIME, '1900-01-01')) AS closed_date ,
                                ISNULL(last_update_date,
                                       CONVERT(DATETIME, '1900-01-01')) AS last_update_date ,
                                ISNULL(broker_key, -4) AS broker_key ,
								c.broker_mapping_key ,
                                ISNULL(catastrophe_type_key, -4) AS catastrophe_type_key ,
								c.catastrophe_type_mapping_key ,
								ISNULL(claimant_key, -4) AS claimant_key ,
                                c.claimant_mapping_key ,
								ISNULL(claim_event_key, -4) AS claim_event_key ,
                                c.claim_event_mapping_key ,
								ISNULL(claim_handler_key, -4) AS claim_handler_key ,
                                c.claim_handler_mapping_key ,
                                -4 AS loss_area_key ,
								ISNULL(claim_status_key, -4) AS claim_status_key ,
                                c.claim_status_mapping_key ,
								ISNULL(severity_code_key, -4) AS severity_code_key ,
								c.severity_code_mapping_key ,
								ISNULL(loss_cause_key, -4) AS loss_cause_key ,
                                c.loss_cause_mapping_key ,
								ISNULL(loss_type_key, -4) AS loss_type_key ,
                                c.loss_type_mapping_key ,
								ISNULL(injury_key, -4) AS injury_type_key ,
                                c.injury_type_mapping_key ,
                                ISNULL(risk_code_key, 0) AS risk_code_key ,
                                is_claims_placeholder ,
                                start_day_key ,
                                ISNULL(end_day_key, 9861) AS end_day_key ,
                                start_datetime ,
                                end_datetime
                      FROM      Insight.mapping.claims c
                                LEFT JOIN insight.mapping.risk_codes rc ON rc.risk_code_mapping_key = c.risk_code_mapping_key
								LEFT JOIN insight.mapping.brokers bk ON bk.broker_mapping_key = c.broker_mapping_key
								LEFT join insight.mapping.injuries inj ON inj.injury_mapping_key = c.injury_type_mapping_key
								LEFT JOIN insight.mapping.claim_events ce ON ce.claim_event_mapping_key = c.claim_event_mapping_key
								left JOIN insight.mapping.claim_handlers ch ON ch.claim_handler_mapping_key = c.claim_handler_mapping_key
								LEFT JOIN insight.mapping.catastrophe_types ct ON ct.catastrophe_type_mapping_key = c.catastrophe_type_mapping_key
								LEFT JOIN insight.mapping.claimants cm ON cm.claimant_mapping_key = c.claimant_mapping_key
								LEFT JOIN insight.mapping.loss_causes lc ON lc.loss_cause_mapping_key = c.loss_cause_mapping_key
								left JOIN Insight.mapping.severity_codes sc ON sc.severity_code_mapping_key = c.severity_code_mapping_key
								left join Insight.mapping.claim_statuses cs ON cs.claim_status_mapping_key = c.claim_status_mapping_key
								left JOIN Insight.mapping.loss_types lt ON lt.loss_type_mapping_key = c.loss_type_mapping_key

                      WHERE     c.source_key = @vn_source_key
                    ) AS src
                ON dest.claim_mapping_key = src.claim_mapping_key
                WHEN MATCHED THEN
                    UPDATE SET claim_key = src.claim_key ,
                              source_key = src.source_key ,
                              policy_key = src.policy_key ,
                              policy_mapping_key = src.policy_mapping_key ,
                              policy_section_key = src.policy_section_key ,
                              policy_section_mapping_key = src.policy_section_mapping_key ,
                              policy_section_detail_key = src.policy_section_detail_key ,
                              policy_section_detail_mapping_key = src.policy_section_detail_mapping_key ,
                              coverage_key = src.coverage_key ,
                              coverage_mapping_key = src.coverage_mapping_key ,
                              claim_section_key = src.claim_section_key ,
                              claim_section_mapping_key = src.claim_section_mapping_key ,
                              claim_reference = src.claim_reference ,
                              loss_description = src.loss_description ,
                              date_of_loss = src.date_of_loss ,
                              advised_date = src.advised_date ,
                              closed_date = src.closed_date ,
                              last_update_date = src.last_update_date ,
							  broker_key = src.broker_key ,
                              broker_mapping_key = src.broker_mapping_key ,
                              catastrophe_type_key = src.catastrophe_type_key ,
                              catastrophe_type_mapping_key = src.catastrophe_type_mapping_key ,
                              claimant_key = src.claimant_key ,
							  claimant_mapping_key = src.claimant_mapping_key ,
                              claim_event_mapping_key = src.claim_event_mapping_key ,
							  claim_event_key = src.claim_event_key ,
                              claim_handler_key = src.claim_handler_key ,
							  claim_handler_mapping_key = src.claim_handler_mapping_key ,
                              loss_area_key = src.loss_area_key ,
							  claim_status_key = src.claim_status_key ,
                              claim_status_mapping_key = src.claim_status_mapping_key ,
							  severity_code_key = src.severity_code_key ,
                              severity_code_mapping_key = src.severity_code_mapping_key ,
							  loss_cause_key = src.loss_cause_key ,
                              loss_cause_mapping_key = src.loss_cause_mapping_key ,
							  loss_type_key = src.loss_type_key ,
                              loss_type_mapping_key = src.loss_type_mapping_key ,
							  injury_type_key = src.injury_type_key ,
                              injury_type_mapping_key = src.injury_type_mapping_key ,
                              risk_code_key = src.risk_code_key ,
                              is_claims_placeholder = src.is_claims_placeholder ,
                              start_day_key = src.start_day_key ,
                              end_day_key = src.end_day_key ,
                              start_datetime = src.start_datetime ,
                              end_datetime = ISNULL(src.end_datetime,
                                                    CONVERT(DATETIME, '9999-12-31 23:59:59.997'))
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT ( claim_mapping_key ,
                             claim_key ,
                             source_key ,
                             policy_key ,
                             policy_mapping_key ,
                             policy_section_key ,
                             policy_section_mapping_key ,
                             policy_section_detail_key ,
                             policy_section_detail_mapping_key ,
                             coverage_key ,
                             coverage_mapping_key ,
                             claim_section_key ,
                             claim_section_mapping_key ,
                             claim_reference ,
                             loss_description ,
                             date_of_loss ,
                             advised_date ,
                             closed_date ,
                             last_update_date ,
							 broker_key ,
                             broker_mapping_key ,
							 catastrophe_type_key ,
                             catastrophe_type_mapping_key ,
							 claimant_key ,
                             claimant_mapping_key ,
							 claim_event_key ,
                             claim_event_mapping_key ,
							 claim_handler_key ,
                             claim_handler_mapping_key ,
                             loss_area_key ,
							 claim_status_key ,
                             claim_status_mapping_key ,
							 severity_code_key ,
                             severity_code_mapping_key ,
							 loss_cause_key ,
                             loss_cause_mapping_key ,
							 loss_type_key ,
                             loss_type_mapping_key ,
							 injury_type_key ,
                             injury_type_mapping_key ,
                             risk_code_key ,
                             is_claims_placeholder ,
                             start_day_key ,
                             end_day_key ,
                             start_datetime ,
                             end_datetime
                           )
                    VALUES ( src.claim_mapping_key ,
                             src.claim_key ,
                             src.source_key ,
                             src.policy_key ,
                             src.policy_mapping_key ,
                             src.policy_section_key ,
                             src.policy_section_mapping_key ,
                             src.policy_section_detail_key ,
                             src.policy_section_detail_mapping_key ,
                             src.coverage_key ,
                             src.coverage_mapping_key ,
                             src.claim_section_key ,
                             src.claim_section_mapping_key ,
                             src.claim_reference ,
                             src.loss_description ,
                             src.date_of_loss ,
                             src.advised_date ,
                             src.closed_date ,
                             src.last_update_date ,
							 src.broker_key ,
                             src.broker_mapping_key ,
							 src.catastrophe_type_key ,
                             src.catastrophe_type_mapping_key ,
							 src.claimant_key ,
                             src.claimant_mapping_key ,
							 src.claim_event_key ,
                             src.claim_event_mapping_key ,
							 src.claim_handler_key ,
                             src.claim_handler_mapping_key ,
                             src.loss_area_key ,
							 src.claim_status_key ,
                             src.claim_status_mapping_key ,
							 src.severity_code_key ,
                             src.severity_code_mapping_key ,
							 src.loss_cause_key ,
                             src.loss_cause_mapping_key ,
							 src.loss_type_key ,
                             src.loss_type_mapping_key ,
							 src.injury_type_key ,
                             src.injury_type_mapping_key ,
                             src.risk_code_key ,
                             src.is_claims_placeholder ,
                             src.start_day_key ,
                             src.end_day_key ,
                             src.start_datetime ,
                             ISNULL(src.end_datetime,
                                    CONVERT(DATETIME, '9999-12-31 23:59:59.997'))
                           )
                WHEN NOT MATCHED BY SOURCE THEN
                    DELETE
                OUTPUT
                    $action
                    INTO @rowcounts;

                SELECT  @insertcount = [INSERT] ,
                        @updatecount = [UPDATE] ,
                        @deletecount = [DELETE]
                FROM    ( SELECT    mergeAction ,
                                    1 rows
                          FROM      @rowcounts
                        ) p PIVOT
			( COUNT(rows) FOR mergeAction IN ( [INSERT], [UPDATE], [DELETE] ) ) as pvt; 
						
		/*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = @insertcount + @updatecount
                        + @deletecount

                SET @v_last_processed_event_id = SCOPE_IDENTITY()
                SET @v_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                                 @v_max_event_id)
                                                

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

                SET @v_user_message = 'Error: Loading dbo.claims between '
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

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
                EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                    @ps_group_name = NULL, @ps_batch_group_name = NULL,
                    @ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END
		

