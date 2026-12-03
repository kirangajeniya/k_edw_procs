-- Database: ETL
-- Schema: dbo
-- Procedure: ME_Update_EDW_Control_Values


CREATE Procedure dbo.ME_Update_EDW_Control_Values @process int

AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: dbo.ME_Update_EDW_Control_Values
* Description: Update [EDW_PREPROD].[dbo].[ME_Update_EDW_Control_Values]
* Update EDW Control Value for Month End /Quarter End Processing for Asia earnings run.
* Parameter -	1 - reset days before month end processing
*				0 - reset days to 7 after month end processing
*/

 DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_end_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

		DECLARE  @accounting_period VARCHAR(50) ,@MEdays INT

  
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  

BEGIN TRY
	BEGIN TRANSACTION 
		-- BEFORE the ME processing
		IF @process =1 

		BEGIN
		
			SELECT  @accounting_period	= CONCAT('''',CONVERT(varchar,ap_c.accounting_period_date, 23),''''),
					@MEdays= DATEDIFF(dd,ap_p.accounting_period_close_date,(ap_c.accounting_period_close_date )) 
			FROM EDW_PREPROD.dbo.accounting_periods ap_c
		 		JOIN EDW_PREPROD.dbo.accounting_periods ap_p
				ON  DATEADD(mm,1,ap_p.accounting_period_date) = ap_c.accounting_period_date
			WHERE  ap_c.accounting_period_date = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager )

			UPDATE EDW_PREPROD.edw2.build_control
			SET control_value_int = @MEdays
			WHERE control_name = 'premium_days_to_stage'

			UPDATE    ReportRunner.dbo.parameters_ssis 
			SET        ParameterValue =   @accounting_period
			WHERE    parametername = 'Period'

			UPDATE EDW_PREPROD.edw2.build_control
			SET control_value_varchar = 'Y'
			where control_name = 'run_edw_earnings_monthend'

		END

		--AFTER the ME processing 
		ELSE IF @process=0 
		BEGIN 
			UPDATE EDW_PREPROD.edw2.build_control
			SET control_value_int = 7
			WHERE control_name = 'premium_days_to_stage'
		END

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
