-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_underwriters_by_source


CREATE PROCEDURE mapping.usp_load_underwriters_by_source
    (
      @ps_source_name VARCHAR(10) = NULL 
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_underwriters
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

                SELECT  @vn_max_key = ISNULL(MAX(underwriter_mapping_key), 0)
                FROM    mapping.underwriters ;
        

                MERGE mapping.underwriters CM
                    USING 
                        ( SELECT    underwriter_mapping_key ,
                                    external_key ,
                                    source_key ,
                                    underwriter_name ,
                                    underwriter_first_name ,
                                    underwriter_last_name ,
                                    to_be_known_as ,
                                    underwriter_code ,
                                    address_key ,
                                    hash_value
                          FROM      AW_STG..underwriter
                          WHERE     source_key = @vn_source_key
                        ) CS
                    ON ( ISNULL(CM.external_key, 0) = ISNULL(CS.external_key, 0)
						 AND CM.underwriter_code = CS.underwriter_code
                         AND cm.source_key = cs.source_key
                       )
                    WHEN NOT MATCHED 
                        THEN  
INSERT  (
          underwriter_mapping_key ,
          external_key ,
          source_key ,
          underwriter_name ,
          underwriter_first_name ,
          underwriter_last_name ,
          to_be_known_as ,
          underwriter_code ,
          hash_value ,
		  insert_batch_key
        )                VALUES
        ( underwriter_mapping_key + @vn_max_key ,
          CS.external_key ,
          CS.source_key ,
          CS.underwriter_name ,
          CS.underwriter_first_name ,
          CS.underwriter_last_name ,
          CS.to_be_known_as ,
          CS.underwriter_code ,
          CS.hash_value , 
		  @v_batch_key
        )
                    WHEN MATCHED AND ( CM.hash_value <> CS.hash_value )
                        THEN 
  UPDATE                 SET
            CM.modify_datetime = GETDATE() ,
            CM.underwriter_name = CS.underwriter_name ,
            CM.underwriter_first_name = CS.underwriter_first_name ,
            CM.underwriter_last_name = CS.underwriter_last_name ,
            CM.to_be_known_as = CS.to_be_known_as ,
            CM.underwriter_code = CS.underwriter_code ,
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

        SET @v_user_message = 'Error: Loading mapping.underwriters between '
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
			,@ps_group_name = NULL, @ps_batch_group_name = NULL, @ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

	END
