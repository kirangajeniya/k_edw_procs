-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_filcodes_2


CREATE PROCEDURE mapping.usp_load_filcodes_2
    (
      @ps_source_name VARCHAR(10) = NULL 
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_filcodes_2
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
        @v_object_name VARCHAR(50),
		@v_work_to_do bit = 0,
		@v_batch_key int 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

	EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name, @ps_batch_key = @v_batch_key OUTPUT

	IF (@v_work_to_do = 1)
	BEGIN
	

    BEGIN TRY 

        BEGIN TRANSACTION 

        DECLARE @vn_max_key INT ,
            @vn_source_key INT 

		
        DECLARE source_cursor CURSOR
        FOR
            SELECT  source_key
            FROM    INSIGHT.dbo.sources
            WHERE   source_name = ISNULL(@ps_source_name, source_name)

        OPEN source_cursor   
        FETCH NEXT FROM source_cursor INTO @vn_source_key

        WHILE @@FETCH_STATUS = 0 
            BEGIN   

                SELECT  @vn_max_key = ISNULL(MAX(filcode_2_mapping_key), 0)
                FROM    mapping.filcodes_2 ;
        

                MERGE mapping.filcodes_2 CM
                    USING 
                        ( SELECT    filcode_2_mapping_key ,
                                    external_key ,
                                    source_key ,
                                    filcode_2_name ,
                                    filcode_2_code ,
                                    hash_value
                          FROM      AW_STG..filcode_2
                          WHERE     source_key = @vn_source_key
                        ) CS
                    ON ( CM.external_key = CS.external_key
                         AND cm.source_key = cs.source_key
                       )
                    WHEN NOT MATCHED 
                        THEN  
INSERT  (
          filcode_2_mapping_key ,
          external_key ,
          source_key ,
          filcode_2_name ,
          filcode_2_code ,
          hash_value ,
		  insert_batch_key
        )                VALUES
        ( filcode_2_mapping_key + @vn_max_key ,
          CS.external_key ,
          CS.source_key ,
          CS.filcode_2_name ,
          CS.filcode_2_code ,
          CS.hash_value , 
		  @v_batch_key
        )
                    WHEN MATCHED AND ( CM.hash_value <> CS.hash_value )
                        THEN 
  UPDATE                 SET
            CM.modify_datetime = GETDATE() ,
            CM.filcode_2_name = CS.filcode_2_name ,
            CM.filcode_2_code = CS.filcode_2_code ,
            CM.hash_value = CS.hash_value, CM.modify_batch_key = @v_batch_key;

				
                FETCH NEXT FROM source_cursor INTO @vn_source_key
            END   

        CLOSE source_cursor   
        DEALLOCATE source_cursor 

						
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
                ROLLBACK TRANSACTION ;
            END

		/* Close the cursor if open to prevent errors in subsequent procs */
		IF CURSOR_STATUS('global','source_cursor')>=0 
			BEGIN
				CLOSE source_cursor
			END
				
		IF CURSOR_STATUS('global','source_cursor')=-1
			BEGIN
				DEALLOCATE source_cursor
			END
	
        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading mapping.filcodes_2 between '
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

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
		EXEC [ETL].[dbo].[etl_batch_close] 
			@ps_process_name = @v_process_name
			,@ps_group_name = NULL, @ps_batch_group_name = NULL
			
		/*Raise error to SQL Agent*/
		
        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

	END
