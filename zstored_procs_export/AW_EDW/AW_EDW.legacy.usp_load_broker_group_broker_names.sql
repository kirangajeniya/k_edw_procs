-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_broker_group_broker_names



CREATE PROC [legacy].[usp_load_broker_group_broker_names]

----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   May 26 2011   
-- Description:  Loads records into legacy.broker_group_broker_names
-- Revision:   
----------------------------------------------------------------------------'  
AS 
    SET NOCOUNT ON  
    SET XACT_ABORT ON  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT   
  
    SET @vn_error = 0  
    SET @vs_process_name = 'legacy.usp_load_broker_group_broker_names'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    BEGIN TRY  
        BEGIN TRANSACTION        

        MERGE legacy.broker_group_broker_names AS load_target
            USING 
                ( SELECT DISTINCT
                            BRKR_NAME AS broker_name ,
                            BRKR_LEGAL_NM AS broker_legal_name ,
                            BRKR_CD AS broker_code ,
                            BRKRGRP_CD AS broker_group_code ,
                            BRKRGRP_NAME AS broker_group ,
                            HIGHLVL_BRKRGRP_NAME AS high_level_broker_group ,
                            CHECKSUM(BRKR_NAME, BRKR_LEGAL_NM, BRKRGRP_CD,
                                     BRKRGRP_NAME, HIGHLVL_BRKRGRP_NAME) AS check_sum
                  FROM      #broker_groups
                  WHERE     BRKRGRP_NAME IS NOT NULL
                ) load_source
            ON ( load_target.broker_code = load_source.broker_code COLLATE database_default )
            WHEN MATCHED AND load_target.check_sum != load_source.check_sum
                THEN UPDATE
                    SET     load_target.broker_name = load_source.broker_name ,
                            load_target.broker_legal_name = load_source.broker_legal_name ,
                            load_target.broker_group_code = load_source.broker_group_code ,
                            load_target.broker_group = load_source.broker_group ,
                            load_target.high_level_broker_group = load_source.high_level_broker_group ,
                            load_target.check_sum = load_source.check_sum ,
                            load_target.modify_datetime = GETDATE()
            WHEN NOT MATCHED BY TARGET 
                THEN 
INSERT  (
          broker_name ,
          broker_legal_name ,
          broker_code ,
          broker_group_code ,
          broker_group ,
          high_level_broker_group ,
          check_sum 
        )           VALUES
        ( broker_name ,
          broker_legal_name ,
          broker_code ,
          broker_group_code ,
          broker_group ,
          high_level_broker_group ,
          check_sum  
        ) ;
  
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG()  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
	    
        SET @vn_max_external_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	    
        SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_external_event_id)
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id    
   
        COMMIT TRANSACTION  
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION ;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY() ;  
        SET @vn_error_state = ERROR_STATE() ;  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .'  
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id  
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE() ;  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH  
