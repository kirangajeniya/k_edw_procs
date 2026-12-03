-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: Update_FullLoadFlag_Procede


CREATE Procedure dbo.Update_FullLoadFlag_Procede
	(
		@FullLoadFlag int
	)
AS
/*
*************************************************************************************************
* Database Name: src_procede_db
* Procedure Name: Procede.Update_FullLoadFlag_Procede
* Description: Update [ETL].[Procede].[Update_FullLoadFlag_Procede]
* Input Parameters:	@FullLoadFlag 0--NO, 1--YES
*/

 DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_end_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

  
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  

BEGIN TRY
	BEGIN TRANSACTION 
		UPDATE [ETL].[Procede].[Procede_Environments]
		SET [FullLoadFlag] = @FullLoadFlag
		WHERE  DatabaseName = 'PROCEDE_PROD'
		
		
	COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH
