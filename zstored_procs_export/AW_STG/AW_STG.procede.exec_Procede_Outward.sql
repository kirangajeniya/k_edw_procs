-- Database: AW_STG
-- Schema: procede
-- Procedure: exec_Procede_Outward


--EXEC aw_stg.procede.exec_Procede_Outward

--'etl.Procede_Data_Extract'
--'etl.Procede_Outward'

/*
SELECT * FROM etl.admin.EtlSsisProcess
--WHERE ProcessID = 106
--WHERE ProcessArguments LIKE '%PKG_ETL_Lloyds_Load_Map_Policy_Direct_RI_ATT_EDW_PreProcede%'
WHERE ProcessArguments LIKE '%procede%'
AND Active = 1


UPDATE etl.admin.EtlSsisProcess
SET ProcessTypeID = 2, ProcessExecutable = 'Staging', ProcessArguments = 'EXEC aw_stg.procede.exec_Procede_Outward'
WHERE ProcessID IN (106)

*/

--D:\ETL\Packages\PROCEDE\LG_Procede_Outward.dtsx

--'etl.Procede_Data_Extract' - new job on dw-uat and ssis-uat, calls catalog package

CREATE PROCEDURE procede.exec_Procede_Outward
AS /*****************************************************************************
	**		Name:	actuarial.exec_Procede_Outward
	**		Desc:	This procedure is called by package MPKG
	**          as part of the daily ETL.
	**
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    10/06/24    Robert Mc Gonigle  Initial creation.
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
        @vs_server_domain AS VARCHAR(50) ,
        @vs_server_name AS VARCHAR(50) ,
        @MonthEndPlusDay INT,
		@DayName VARCHAR(9),
		@procExecutedThisMonth SMALLINT,
		@daysAfterMonthEnd INT,
		@part7ExecutedThisMonth SMALLINT;
    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
    SET @vs_server_domain = ( SELECT    domain
                              FROM      etl.support.server_domain
                            )

	BEGIN TRY

	  --calls job on dw-uat, which calls job on ssis-uat, which calls catalog package
      EXEC msdb.dbo.sp_start_job_wait @job_name = 'ProCede.outward_bridge', @step_name = 'Run Procede Outward Bridge'

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_process_end_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;

    END TRY
    BEGIN CATCH
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;

		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';
		/*Raise error to SQL Agent*/
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
    END CATCH;

