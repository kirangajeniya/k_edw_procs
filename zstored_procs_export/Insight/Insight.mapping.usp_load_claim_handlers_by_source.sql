-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_claim_handlers_by_source


CREATE PROCEDURE mapping.usp_load_claim_handlers_by_source
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
    **
	**		Name:	mapping.usp_load_claim_handlers_by_source
	**		Desc:	Loads claim handlers/exaimers for all source systems
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		05/30/2012  Jeff Devine     Initial version of code
	**
	**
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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT 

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
                FROM    INSIGHT.dbo.sources
                WHERE   source_name = @ps_source_name;

                SELECT  @vn_max_key = ISNULL(MAX(claim_handler_mapping_key), 0)
                FROM    mapping.claim_handlers; 
      
                MERGE mapping.claim_handlers CM
                USING
                    ( SELECT    claim_handler_mapping_key ,
                                external_key ,
                                source_key ,
                                claim_handler_code ,
                                full_name ,
                                first_name ,
                                last_name ,
                                title ,
                                email ,
                                hash_value ,
                                map_on
                      FROM      AW_STG.dbo.claim_handler
                      WHERE     source_key = @vn_source_key
                    ) CS
                ON ( ( cs.map_on = 1
                       AND CM.external_key = CS.external_key
                       AND cm.source_key = cs.source_key
                     )
                     OR ( cs.map_on = 2
                          AND CM.claim_handler_code = CS.claim_handler_code
                          AND cm.source_key = cs.source_key
                        )
                   )
                WHEN NOT MATCHED THEN
                    INSERT ( claim_handler_mapping_key ,
                             external_key ,
                             source_key ,
                             claim_handler_code ,
                             full_name ,
                             first_name ,
                             last_name ,
                             title ,
                             email ,
                             hash_value ,
                             insert_batch_key 
                           )
                    VALUES ( claim_handler_mapping_key + @vn_max_key ,
                             CS.external_key ,
                             CS.source_key ,
                             CS.claim_handler_code ,
                             CS.full_name ,
                             CS.first_name ,
                             CS.last_name ,
                             CS.title ,
                             CS.email ,
                             CS.hash_value ,
                             @v_batch_key
                           )
                WHEN MATCHED AND ( CM.hash_value <> CS.hash_value ) THEN
                    UPDATE SET CM.claim_handler_code = CS.claim_handler_code ,
                              CM.full_name = CS.full_name ,
                              CM.first_name = CS.first_name ,
                              CM.last_name = CS.last_name ,
                              CM.title = CS.title ,
                              CM.email = CS.email ,
                              CM.modify_datetime = GETDATE() ,
                              CM.hash_value = CS.hash_value ,
                              CM.modify_batch_key = @v_batch_key;
						
		/*Gather info for etl_controller*/
			
                SET @v_rows_processed = ROWCOUNT_BIG()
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

                SET @v_user_message = 'Error: Loading claim_handlers between '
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
                    @ps_group_name = NULL, @ps_batch_group_name = NULL
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH	

        END
