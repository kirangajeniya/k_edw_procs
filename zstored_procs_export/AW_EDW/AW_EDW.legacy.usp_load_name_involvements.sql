-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_name_involvements


CREATE PROC legacy.usp_load_name_involvements
----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   Oct 18 2010   
-- Description:  Loads records into legacy.name_involvements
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
    SET @vs_process_name = 'legacy.usp_load_name_involvements'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    BEGIN TRY  
        BEGIN TRANSACTION  
  
        
        MERGE legacy.name_involvements AS load_target
            USING 
                ( SELECT DISTINCT
                            LTRIM(RTRIM(ZNNA.NANACD)) AS company_code ,
                            LTRIM(RTRIM(ZNNA.NANANM)) AS company_name ,
                            CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUMA.MAPORF))) AS policy_number ,
                            LTRIM(RTRIM(ZUNI.NINUCD)) AS name_involvement_code ,
                            LTRIM(RTRIM(ZHNK.NKNUDS)) AS name_involvement ,
                            LTRIM(RTRIM(ZUNI.NIMANU)) AS master_number ,
                            LTRIM(RTRIM(ZUNI.NIMASE)) AS master_sequence ,
                            CHECKSUM(LTRIM(RTRIM(ZNNA.NANACD)),
                                     LTRIM(RTRIM(ZNNA.NANANM)),
                                     CONVERT(VARCHAR(255), LTRIM(RTRIM(ZUMA.MAPORF))),
                                     LTRIM(RTRIM(ZUNI.NINUCD)),
                                     LTRIM(RTRIM(ZHNK.NKNUDS)),
                                     LTRIM(RTRIM(ZUNI.NIMANU)),
                                     LTRIM(RTRIM(ZUNI.NIMASE))) AS check_sum
                  FROM      SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
                            INNER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType ZHNK ON ZUNI.NINUCD = ZHNK.NKNUCD
                            INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA ON ZUNI.NINACD = ZNNA.NANACD
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUNI.NIMANU = ZUMA.MAMANU
                                                              AND ZUNI.NIMASE = ZUMA.MAMASE
                  WHERE     NINIMS <> '2'
                ) load_source
            ON ( load_target.company_code = load_source.company_code
                 AND load_target.name_involvement_code = load_source.name_involvement_code
                 AND load_target.master_number = load_source.master_number
                 AND load_target.master_sequence = load_source.master_sequence
               )
            WHEN MATCHED AND load_target.check_sum != load_source.check_sum
                THEN
			UPDATE
                    SET     company_code = load_source.company_code ,
                            company_name = load_source.company_name ,
                            policy_number = load_source.policy_number ,
                            name_involvement_code = load_source.name_involvement_code ,
                            name_involvement = load_source.name_involvement ,
                            master_number = load_source.master_number ,
                            master_sequence = load_source.master_sequence ,
                            check_sum = load_source.check_sum ,
                            modified_datetime = GETDATE()
            WHEN NOT MATCHED BY TARGET 
                THEN 
INSERT  (
          company_code ,
          company_name ,
          policy_number ,
          name_involvement_code ,
          name_involvement ,
          master_number ,
          master_sequence ,
          check_sum 
          
        )           VALUES
        ( company_code ,
          company_name ,
          policy_number ,
          name_involvement_code ,
          name_involvement ,
          master_number ,
          master_sequence ,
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
    
