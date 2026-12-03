-- Database: ETL
-- Schema: build
-- Procedure: usp_TraceDailyProcess


CREATE   PROCEDURE [build].usp_TraceDailyProcess (
		@process_name varchar(1024),
		@accounting_period DATE,
		@build_start_datetime DATETIME,
		@builds_count int
	)
AS 
/*
 *	Name:			TraceDailyProcess
 *	Author:			Vl.Savchuk
 *	Date:			2025-04-22
 *	Description:	Proc to Trace Daily Processes parameters
*/
BEGIN
	INSERT INTO ETL.build.daily_trace_log
	(
		process_name,
		accounting_period,
		build_start_datetime ,
		builds_count
	)
	VALUES
	(
		@process_name,
		@accounting_period,
		@build_start_datetime ,
		@builds_count
	)
END
