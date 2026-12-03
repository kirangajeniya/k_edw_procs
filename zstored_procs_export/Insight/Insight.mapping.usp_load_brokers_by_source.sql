-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_brokers_by_source


CREATE PROCEDURE mapping.usp_load_brokers_by_source
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_brokers_by_source
	**		Desc:	add description here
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

    SELECT  @vn_source_key = source_key
        FROM    INSIGHT..sources
        WHERE   source_name = @ps_source_name ;

        SELECT  @vn_max_key = ISNULL(MAX(broker_mapping_key), 0)
        FROM    mapping.brokers ; 

      
        MERGE mapping.brokers CM
            USING 
                ( SELECT    broker_mapping_key ,
                            source_key ,
                            external_key ,
                            broker_reference ,
                            to_be_known_as ,
                            broker_code ,
                            broker_name ,
                            DnB_number ,
                            address_key ,
                            AM_best_rating ,
                            CIF_number ,
                            NIF_number ,
                            capital ,
                            annual_revenue ,
                            hash_value
                  FROM      AW_STG..broker
                  WHERE     source_key = @vn_source_key
                ) CS
            ON ( CM.broker_code = CS.broker_code
                 AND cm.source_key = cs.source_key
               )
            WHEN NOT MATCHED 
                THEN  
INSERT  (
          broker_mapping_key ,
          source_key ,
          external_key ,
          broker_reference ,
          to_be_known_as ,
          broker_code ,
          broker_name ,
          DnB_number ,
          address_key ,
          AM_best_rating ,
          CIF_number ,
          NIF_number ,
          capital ,
          annual_revenue ,
          hash_value,
		  insert_batch_key
        )           VALUES
        ( broker_mapping_key + @vn_max_key ,
          CS.source_key ,
          CS.external_key ,
          CS.broker_reference ,
          CS.to_be_known_as ,
          CS.broker_code ,
          CS.broker_name ,
          CS.DnB_number ,
          CS.address_key ,
          CS.AM_best_rating ,
          CS.CIF_number ,
          CS.NIF_number ,
          CS.capital ,
          CS.annual_revenue ,
          hash_value, 
		  @v_batch_key
        )
            WHEN MATCHED AND ( CM.hash_value <> CS.hash_value )
                THEN 
  UPDATE            SET
            CM.broker_reference = CS.broker_reference ,
            CM.to_be_known_as = CS.to_be_known_as ,
            CM.broker_code = CS.broker_code ,
            CM.broker_name = CS.broker_name ,
            CM.DnB_number = CS.DnB_number ,
            CM.address_key = CS.address_key ,
            CM.AM_best_rating = CS.AM_best_rating ,
            CM.CIF_number = CS.CIF_number ,
            CM.NIF_number = CS.NIF_number ,
            CM.capital = CS.capital ,
            CM.annual_revenue = CS.annual_revenue ,
            CM.modify_datetime = GETDATE() ,
            CM.hash_value = CS.hash_value, CM.modify_batch_key = @v_batch_key;

						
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

        SET @v_user_message = 'Error: Loading mapping.brokers between '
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




        
        