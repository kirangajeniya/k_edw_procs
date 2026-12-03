-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_policy_sections_by_source


CREATE PROCEDURE [dbo].[usp_load_policy_sections_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_load_policies
	**		Desc:	add description herea
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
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

                SELECT  @vn_max_key = ISNULL(MAX(policy_key), 0)
                FROM    dbo.policy_sections;
        
                DECLARE @rowcounts TABLE
                    (
                      mergeAction NVARCHAR(10)
                    );

                DECLARE @insertCount INT ,
                    @updateCount INT ,
                    @deleteCount INT;

                -- MERGE START
                MERGE dbo.policy_sections AS dest
                USING
                    ( SELECT    policy_section_mapping_key ,
                                policy_section_key ,
                                polsec.source_key ,
                                policy_key ,
                                policy_mapping_key ,
                                policy_section_name ,
                                policy_section_reference ,
                                ISNULL(secsta.section_status_key, -4) AS section_status_key ,
                                secsta.section_status_mapping_key ,
                                ISNULL(at.applicable_treaty_key, -4) AS applicable_treaty_key ,
                                ISNULL(at.applicable_treaty_mapping_key, -4) AS applicable_treaty_mapping_key ,
                                is_single_risk ,
                                policy_section_start_date ,
                                start_day_key ,
                                end_day_key ,
                                etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                ISNULL(etl.dbo.get_sql_date(end_day_key), CONVERT(datetime, '9999-12-31 23:59:59.997')) AS end_datetime
                      FROM      mapping.policy_sections polsec
                                LEFT JOIN mapping.section_statuses secsta ON polsec.section_status_mapping_key = secsta.section_status_mapping_key
                                LEFT JOIN mapping.applicable_treaties at ON polsec.applicable_treaty_mapping_key = at.applicable_treaty_mapping_key
                      WHERE     polsec.source_key = @vn_source_key
                    ) AS src
                ON dest.policy_section_mapping_key = src.policy_section_mapping_key
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT ( policy_section_mapping_key ,
                             policy_section_key ,
                             source_key ,
                             policy_key ,
                             policy_mapping_key ,
                             policy_section_name ,
                             policy_section_reference ,
                             section_status_key ,
                             section_status_mapping_key ,
                             applicable_treaty_key ,
                             applicable_treaty_mapping_key ,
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
                             section_status_mapping_key ,
                             applicable_treaty_key ,
                             applicable_treaty_mapping_key ,
                             is_single_risk ,
                             policy_section_start_date ,
                             start_day_key ,
                             end_day_key ,
                             start_datetime ,
                             ISNULL(end_datetime, CONVERT(datetime, '9999-12-31 23:59:59.997'))
			               )
                WHEN MATCHED THEN
                    UPDATE SET policy_section_key = src.policy_section_key ,
                              policy_section_mapping_key = src.policy_section_mapping_key ,
                              source_key = src.source_key ,
                              policy_key = src.policy_key ,
                              policy_mapping_key = src.policy_mapping_key ,
                              policy_section_name = src.policy_section_name ,
                              policy_section_reference = src.policy_section_reference ,
                              section_status_key = src.section_status_key ,
                              section_status_mapping_key = src.section_status_mapping_key ,
                              applicable_treaty_key = src.applicable_treaty_key ,
                              applicable_treaty_mapping_key = src.applicable_treaty_mapping_key ,
                              is_single_risk = src.is_single_risk ,
                              start_day_key = src.start_day_key ,
                              end_day_key = src.end_day_key ,
                              start_datetime = src.start_datetime ,
                              dest.end_datetime = ISNULL(src.end_datetime, CONVERT(datetime, '9999-12-31 23:59:59.997'))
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
				( COUNT(rows) FOR mergeAction IN ( [INSERT], [UPDATE],
                                                   [DELETE] ) ) as pvt;
				-- MERGE END 
						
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

                SET @v_user_message = 'Error: Loading dbo.policy_sections between '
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
	

