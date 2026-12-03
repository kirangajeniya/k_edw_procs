-- Database: ETL
-- Schema: dbo
-- Procedure: ME_Weekly_Reallocation


CREATE Procedure dbo.ME_Weekly_Reallocation

AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: dbo.ME_Weekly_Reallocation
* Description: Call Reallocation SP - 
* To run Day of the close for Month End /Quarter End Processing - after the Weekly Allocation job
*/

 DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_end_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

		DECLARE  @accounting_period VARCHAR(10)

  
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  

BEGIN TRY
	--BEGIN TRANSACTION 

	

			SELECT  @accounting_period = CONVERT(VARCHAR(10), accounting_period_end_date, 101)
			FROM EDW_PREPROD.dbo.accounting_periods ap_c
		 	WHERE  ap_c.accounting_period_date = (SELECT TOP 1 current_partition_date FROM  EDW_PREPROD..partition_manager )

		-- run treaty reallocations due to exposure changes at source
			EXEC EDW_PREPROD.dbo.usp_reallocate_subject_premium @Period = @accounting_period
		--	GO

			EXEC EDW_PREPROD.dbo.usp_verify_subject_premium @Period = @accounting_period
		--	GO
		
		
	--COMMIT TRANSACTION 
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
