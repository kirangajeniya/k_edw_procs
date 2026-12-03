-- Database: AW_STG
-- Schema: actuarial
-- Procedure: exec_PKG_ETL_Actuarial

--EXEC actuarial.exec_PKG_ETL_Actuarial
CREATE PROCEDURE actuarial.exec_PKG_ETL_Actuarial
AS /*****************************************************************************
	**		Name:	actuarial.exec_PKG_ETL_Actuarial
	**		Desc:	This procedure is called by package PKG_ETL_ALL_PostLoad
	**          as part of the daily ETL. It MUST RUN AFTER THE load_darwin_earnings STEP!
	**
	**          This procedure calls job etl.load_PKG_ETL_Actuarial on the dw server
	**          which in turn calls job etl.load_PKG_ETL_Actuarial on the etl server,
	**          which executes package PKG_ETL_Actuarial.
	**          The reason for two etl.load_PKG_ETL_Actuarial jobs is to work
	**          around a 'double-hop' issue. That is, we could not call the
	**          etl.load_PKG_ETL_Actuarial job on the etl server directly from this proc.
	**          We use a stored procedure to call the package so that we can fit
	**          the package into the calling mechanism of PKG_ETL_ALL_PostLoad,
	**          i.e. PKG_ETL_ALL_PostLoad is best suited to calling stored procedures.
	**          Note that this proc only calls the etl.load_PKG_ETL_Actuarial job on production.
	**
	**
	**
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    09/19/16    Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #2781. INC0311807, CCB #7486.
  **    10/04/16    Robert Mc Gonigle  Updated to also call etl.load_PKG_ETL_NorthAmerica
  **                                   on day 2 after month end.
	**                                   AccuRev #2861. INC0315099, CCB #7569.
	**    12/02/16    Robert Mc Gonigle  Revised code to determine month end +2 day.
	**                                   AccuRev #3088. INC0331217, CCB #7873.
	**    22/06/20   Jerry Fernandez    Updated Script to run the load_PKG_ETL_Actuarial job only on Sundays.
	**	  2021-03-02  Colin Daley		SD-144276 Schedule monthly earnings report job
	**    2021-05-25  Colin Daley		SD-150175 Schedule Lloyds Part 7 Monthly
	**    2021-12-03  Colin Daley		SD-171664 Due to impact on monthend processing, earliest earnings report will run is month end plus 7
	**    2022-08-16  Colin Daley		SD-203570 Improve Lloyds Part 7 schedule
	**	  2024-02-26  Colin Daley		SD-269801 schedule UWOPS datamart build
	**	  2024-07-26  Colin Daley		SD-296695 schedule master data services load
	**	  2025-04-16  Colin Daley		DENG-40 removing master data services load from schedule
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
	SET @DayName = DATEName(DW, GETDATE())
	SET @procExecutedThisMonth = (SELECT DISTINCT COALESCE ((SELECT 1 FROM [ETL].[dbo].[etl_controller] WHERE process_name = 'actuarial.exec_PKG_ETL_Actuarial' AND CONVERT(DATE,PROCESS_END_DATETIME) BETWEEN CONVERT(DATE,DATEADD(month, DATEDIFF(month, 0, GETDATE()), 0)) AND EOMONTH(GETDATE())),
															(SELECT 1 FROM [ETL].[dbo].[etl_history] WHERE process_name = 'actuarial.exec_PKG_ETL_Actuarial'  AND CONVERT(DATE,PROCESS_END_DATETIME) BETWEEN CONVERT(DATE,DATEADD(month, DATEDIFF(month, 0, GETDATE()), 0)) AND EOMONTH(GETDATE())),
															0))
	SET @daysAfterMonthEnd = (SELECT DATEDIFF(DAY,(SELECT MAX(closedate) FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END WHERE closedate < GETDATE()),GETDATE()))
	SET @part7ExecutedThisMonth = (SELECT TOP 1 1 FROM etl.[audit].[PackageExecutionLog] WHERE packagename = 'create_output_files'AND FailureTask IS NULL AND CAST(endtime AS DATE) BETWEEN CONVERT(DATE,DATEADD(month, DATEDIFF(month, 0, GETDATE()), 0)) AND EOMONTH(GETDATE()))
    
	BEGIN TRY

		IF (@DayName ='Sunday')
		BEGIN
				IF (@vs_server_domain = 'UAT')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'etl.load_PKG_ETL_Actuarial' , @output_flag =0
				END

				-- Call a job on the dw server which will in turn call the Actuarial job on the etl server.
				IF (@vs_server_domain = 'PRD')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'etl.load_PKG_ETL_Actuarial' , @output_flag =0
				END
		END
        --find out if we're in the month end period, and if so what day
        EXEC EDW_PREPROD.dbo.Month_End_Plus_Day @MonthEndPlusDay = @MonthEndPlusDay OUTPUT
        --if it is day 2 after month end, also run the etl.load_PKG_ETL_NorthAmerica job
        IF (@MonthEndPlusDay = 2)
        BEGIN
          -- Call North America job
          IF (@vs_server_domain = 'UAT')
				  BEGIN
					  EXEC msdb..sp_start_job @job_name =  'etl.load_PKG_ETL_NorthAmerica' , @output_flag =0
				  END
				  IF (@vs_server_domain = 'PRD')
				  BEGIN
					  EXEC msdb..sp_start_job @job_name =  'etl.load_PKG_ETL_NorthAmerica' , @output_flag =0
				  END

        END
		
		-- SD-144276 calls the reporting earnings job. it will only run once per month after the new ceded earnings are loaded.
		-- SD-171664 Due to impact on monthend processing, only runs on month end plus 7
		IF (@daysAfterMonthEnd > 6)
		BEGIN
			IF (@vs_server_domain = 'UAT')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'Reporting_Earnings_FPA_dw' , @output_flag =0
			END

			IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'Reporting_Earnings_FPA_dw' , @output_flag =0
			END
		END

		-- SD-150175 Schedule Lloyds Part 7 Monthly
		IF (ISNULL(@part7ExecutedThisMonth,0) <> 1)
		BEGIN
			IF (@vs_server_domain = 'UAT')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'kal.Lloyds_Part_7' , @output_flag =0
					END

					IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'kal.Lloyds_Part_7' , @output_flag =0
			END
		END
		-- SD-150175 If this proc did not run successfully on the first day of the month, run on second day, and so on
		IF (DATEPART(DAY, GETDATE()) <> 1 AND @procExecutedThisMonth = 0)  
		BEGIN
					IF (@vs_server_domain = 'UAT')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'kal.Lloyds_Part_7' , @output_flag =0
					END

					IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC msdb..sp_start_job @job_name =  'kal.Lloyds_Part_7' , @output_flag =0
			END
		END

		-- SD-269801 schedule UWOPS datamart build, weekly full load
		IF (@DayName ='Sunday')
		BEGIN
				IF (@vs_server_domain = 'UAT')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'ssis.UWops_Dashboard_Load_Weekly' , @output_flag =0
				END

				-- Call a job on the dw server which will in turn call the Actuarial job on the etl server.
				IF (@vs_server_domain = 'PRD')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'ssis.UWops_Dashboard_Load_Weekly' , @output_flag =0
				END
		END

		-- SD-269801 schedule UWOPS datamart build, incremental load
		IF (@DayName <> 'Sunday')
		BEGIN
				IF (@vs_server_domain = 'UAT')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'ssis.UWops_Dashboard_Load' , @output_flag =0
				END

				-- Call a job on the dw server which will in turn call the Actuarial job on the etl server.
				IF (@vs_server_domain = 'PRD')
				BEGIN
					EXEC msdb..sp_start_job @job_name =  'ssis.UWops_Dashboard_Load' , @output_flag =0
				END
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

