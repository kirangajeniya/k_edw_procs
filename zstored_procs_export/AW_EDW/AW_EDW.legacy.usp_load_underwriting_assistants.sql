-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_underwriting_assistants


CREATE PROC legacy.usp_load_underwriting_assistants
----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   Oct 18 2010   
-- Description:  Loads records into legacy.underwriting_assistants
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
    SET @vs_process_name = 'legacy.usp_load_underwriting_assistants'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    BEGIN TRY  
        BEGIN TRANSACTION  
  
        
        MERGE legacy.underwriting_assistants AS load_target
            USING 
                ( SELECT	DISTINCT
                            BE_ID AS be_id ,
                            BE_NAME AS underwriting_assistant_full_name ,
                            U_A_CD AS underwriting_assistant_code ,
                            u_a_first_nm AS underwriting_assistant_first_name ,
                            u_a_last_nm AS underwriting_assistant_last_name ,
                            CHECKSUM(BE_NAME, U_A_CD, u_a_first_nm,
                                     u_a_last_nm) AS check_sum
                  FROM      edw_preprod.dbo.ATT_U_A
                  WHERE     END_DATE = '12/31/9999'
                            AND BE_NAME <> 'Not classified at this level'
                ) load_source
            ON ( load_target.be_id = load_source.be_id )
            WHEN MATCHED AND load_target.check_sum != load_source.check_sum
                THEN
			UPDATE
                    SET     underwriting_assistant_code = load_source.underwriting_assistant_code ,
                            underwriting_assistant_full_name = load_source.underwriting_assistant_full_name ,
                            underwriting_assistant_first_name = load_source.underwriting_assistant_first_name ,
                            underwriting_assistant_last_name = load_source.underwriting_assistant_last_name ,
                            check_sum = load_source.check_sum ,
                            modified_datetime = GETDATE()
            WHEN NOT MATCHED BY TARGET 
                THEN 
INSERT  (
          underwriting_assistant_code ,
          underwriting_assistant_full_name ,
          underwriting_assistant_first_name ,
          underwriting_assistant_last_name ,
          be_id ,
          check_sum 
          
        )           VALUES
        ( underwriting_assistant_code ,
          underwriting_assistant_full_name ,
          underwriting_assistant_first_name ,
          underwriting_assistant_last_name ,
          be_id ,
          check_sum 
          
        )
            WHEN NOT MATCHED BY SOURCE 
                THEN 
        DELETE ;
  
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
    
