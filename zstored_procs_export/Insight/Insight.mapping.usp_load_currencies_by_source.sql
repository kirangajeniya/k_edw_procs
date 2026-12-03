-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_currencies_by_source


CREATE  PROC mapping.usp_load_currencies_by_source 
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_currencies_by_source
	**		Desc:	load mapping currencies into INSIGHT
	**		Tables: INSIGHT.mapping.currencies
	**			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		11/13/2012	Simon Assender	Updated to fit into template with logging
	**		11/14/2012	Simon Assender	Changed to only be a type 1 SCD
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

        SELECT  @vn_source_key = source_key
        FROM    INSIGHT..sources
        WHERE   source_name = @ps_source_name ;

        SELECT  @vn_max_key = ISNULL(MAX(currency_mapping_key), 0)
        FROM    mapping.currencies ; 


MERGE mapping.currencies CM
    USING 
        ( SELECT    currency_mapping_key ,
                    source_key ,
                    external_key ,
                    currency_code ,
                    currency_name ,
                    iso_currency_key,
                    hash_value
          FROM      AW_STG.dbo.currency
          WHERE     source_key = @vn_source_key
        ) CS
    ON ( CM.currency_code = CS.currency_code
         AND cm.source_key = cs.source_key
       )
    WHEN NOT MATCHED 
        THEN  
INSERT  (
          currency_mapping_key ,
          source_key ,
          external_key ,
          currency_code ,
          currency_name ,
          iso_currency_key,
          --start_datetime ,
          --start_day_key ,
          hash_value  ,
		  insert_batch_key
        ) VALUES
        ( currency_mapping_key + @vn_max_key ,
          CS.source_key ,
          cs.external_key ,
          CS.currency_code ,
          CS.currency_name ,
          iso_currency_key,
          --GETDATE() ,
          --etl.dbo.get_day_key(GETDATE()) ,
          hash_value, 
		  @v_batch_key
        )
    WHEN MATCHED AND ( CM.hash_value <> CS.hash_value )
        THEN 
  UPDATE  SET
            --CM.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
            --CM.end_datetime = GETDATE() ,
            CM.modify_datetime = GETDATE() ,
            CM.currency_name = CS.currency_name,
            CM.iso_currency_key  = CS.iso_currency_key,
			cm.hash_value = cs.hash_value ,
			cm.modify_batch_key = @v_batch_key
            ;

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

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading mapping.currencies between '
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
