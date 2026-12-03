-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_check_premium_completion


--exec dbo.usp_check_premium_completion

CREATE PROCEDURE dbo.usp_check_premium_completion
AS
  /*****************************************************************************
	**		Name:	dbo.usp_check_premium_completion
	**		Desc:	This procedure is called by a job (called by job dw.run_result_checker)
	**    and just waits for the premium and horizon extracts to complete.
	**    Once this procedure completes, the accumulation procs will execute.
	**
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  03/31/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #2031. INC0274915, CCB #6589.
  **	  04/01/2016  Robert Mc Gonigle  Removed TRY/CATCH as we want a time-out
  **                                   error to halt the calling proc.
	**                                   AccuRev #2041. INC0275591, CCB #6594.
  **	  09/23/2016  Robert Mc Gonigle  Make the success of the Labuan data load
  **                                   non-essential to the accumulation procs
  **                                   being allowed to execute.
	**                                   AccuRev #2794. INC0313021, CCB #7526.
	******************************************************************************/

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50) ,
        @WarningMessage VARCHAR(200) ,
        @time_waiting INT = 0,
        @start_time DATETIME = GETDATE(),
        @run_accumulation_procs INT = 0

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
  
      WHILE ( @run_accumulation_procs = 0 )
        BEGIN
            IF @time_waiting > 40
                BEGIN                   
                    SET @WarningMessage = 'AAO accumulation load waited too long for prerequisite jobs to complete.';
                    THROW 500001, @WarningMessage, 1;
                END;
            ELSE
                BEGIN
                    WAITFOR DELAY '00:00:15';	
                END;
            SET @time_waiting = DATEDIFF(MINUTE, @start_time, GETDATE());
            SET NOCOUNT ON
            DECLARE @NextRun table (run_now bit, today_key int)
            --run_now should be zero for all entries before we execute
            --the accumulation procs. Zero indicates that the package
            --has executed in the last 24 hours.
            INSERT @NextRun (run_now, today_key)
            EXEC etl.dbo.usp_get_next_run_status @ps_process_name = 'PKG_ETL_Horizon'
            INSERT @NextRun (run_now, today_key)
            EXEC etl.dbo.usp_get_next_run_status @ps_process_name = 'premium_hongkong_extract'
            INSERT @NextRun (run_now, today_key)
            EXEC etl.dbo.usp_get_next_run_status @ps_process_name = 'premium_singapore_extract'
            --Labuan data is not currently included in the accumulation reports
            --INSERT @NextRun (run_now, today_key)
            --EXEC etl.dbo.usp_get_next_run_status @ps_process_name = 'premium_labuan_extract'

            --If all our run_now values are zero, then we can execute the accumulation procs
            SELECT @run_accumulation_procs = CASE WHEN SUM(CAST(run_now AS int)) != 0 THEN 0 ELSE 1 END FROM @NextRun
            DELETE FROM @NextRun
        END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_process_end_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;
       