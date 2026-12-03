-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_profit_sharing


CREATE PROCEDURE dbo.usp_process_profit_sharing
	@Period VARCHAR(10)
AS

	/*****************************************************************************
	**		Name:	usp_process_profit_sharing
	**		Desc:	Master proc for profit sharing calculation that will take params and call 
	**				specific profit sharing calculations
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/20/2012	Tom Pickrell	Initial version
	**
	**
	******************************************************************************/


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION
					    
		IF isdate(@Period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
			
		/******************************************************************************************************************
		Get the earnings by reserve group for the period being processes
		*******************************************************************************************************************/

		EXEC IBNR.dbo.usp_process_profit_sharing_earnings_by_resrve_group @Period

		/******************************************************************************************************************
		Get the losses by reserve group for the period being processes
		*******************************************************************************************************************/

		EXEC IBNR.dbo.usp_process_profit_sharing_losses_by_resrve_group @Period

		/******************************************************************************************************************
		Delete any previously loaded data in the DW_PROFIT_SHARING_DETAIL table for the period being processed
		*******************************************************************************************************************/

		DELETE FROM IBNR.dbo.DW_PROFIT_SHARING_DETAIL
			WHERE accounting_period = @vdtPeriodDate

		/******************************************************************************************************************
		Call the individual program data load procs
		*******************************************************************************************************************/

		EXEC IBNR.dbo.usp_process_profit_sharing_psychiatrists @Period

		EXEC IBNR.dbo.usp_process_profit_sharing_psychologists @Period

		EXEC IBNR.dbo.usp_process_profit_sharing_alliedapa @Period

		EXEC IBNR.dbo.usp_process_profit_sharing_pgu @Period

		EXEC IBNR.dbo.usp_process_profit_sharing_k_and_b @Period

		EXEC IBNR.dbo.usp_process_profit_sharing_slrr @Period

		/******************************************************************************************************************
		Call the profit sharing calculation proc
		*******************************************************************************************************************/

		EXEC IBNR.dbo.usp_process_profit_sharing_calc_amounts @Period

		SET @v_user_message = 'Profit sharing for ' + @Period + ' has been calculated'

    ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

