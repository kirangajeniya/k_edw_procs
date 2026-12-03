-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_reassureds


CREATE PROC legacy.usp_load_reassureds
----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   Oct 18 2010   
-- Description:  Loads records into legacy.reassureds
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
    SET @vs_process_name = 'legacy.usp_load_reassureds'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    BEGIN TRY  
        BEGIN TRANSACTION  
  
        
        MERGE legacy.reassureds AS load_target
            USING 
                ( SELECT    BE_ID ,
                            BE_NAME AS reassured_name ,
                            REASSRD_CODE AS reassured_code ,
                            REASSRD_CTRY AS reassured_country ,
                            REASSRD_D_AND_B AS reassured_dnb ,
                            REASSRD_LEGAL_NM AS reassured_legal_name ,
                            REASSRD_REG AS reassured_region ,
                            REASSRD_ST AS reassured_state ,
                            CHECKSUM(BE_NAME, REASSRD_CODE, REASSRD_CTRY,
                                     REASSRD_D_AND_B, REASSRD_LEGAL_NM,
                                     REASSRD_REG, REASSRD_ST) AS check_sum
                  FROM      EDW_PREPROD..ATT_REASSRD
                  WHERE     END_DATE = '12/31/9999'
                            AND BE_NAME <> 'Not classified at this level'
                ) load_source
            ON ( load_target.be_id = load_source.be_id )
            WHEN MATCHED 
                THEN
			UPDATE
                    SET     reassured_code = load_source.reassured_code ,
                            reassured_name = load_source.reassured_name ,
                            reassured_legal_name = load_source.reassured_legal_name ,
                            reassured_country = load_source.reassured_country ,
                            reassured_region = load_source.reassured_region ,
                            reassured_dnb = load_source.reassured_dnb ,
                            reassured_state = load_source.reassured_state
            WHEN NOT MATCHED BY TARGET 
                THEN 
INSERT  (
          reassured_code ,
          reassured_name ,
          reassured_legal_name ,
          reassured_country ,
          reassured_region ,
          reassured_dnb ,
          reassured_state ,
          be_id ,
          check_sum
        )           VALUES
        ( reassured_code ,
          reassured_name ,
          reassured_legal_name ,
          reassured_country ,
          reassured_region ,
          reassured_dnb ,
          reassured_state ,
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
    
