-- Database: ETL
-- Schema: dbo
-- Procedure: usp_Get_Edw_BuildStatus2


/* Vl.Savchuk 2025-10-30

@mode
	OnError
	OnStart
	OnProcess
	OnFinish


*/

CREATE   PROCEDURE dbo.usp_Get_Edw_BuildStatus2 (@mode AS VARCHAR(10) = 'OnProcess')
AS
BEGIN
SET NOCOUNT ON; 
   
    DECLARE @source_key INT ,
			@buildgroup	VARCHAR(100),
			@process	VARCHAR(100),
			@start_datetime DATETIME,
			@message VARCHAR(1000)
	
	IF @mode = 'OnError'
	BEGIN
		SELECT	@process=configurationpath
		FROM	etl.dbo.etl_run_control_edw2 WHERE source_key>=0 AND is_running = 1 AND isnull(completed_currentbuild,0)=0

		SET	@message = 'edw2_master failed at ' + @process + '.'
	END

	IF @mode = 'OnStart'
	BEGIN
		SELECT	@process=configuredvalue, @start_datetime=start_datetime 
		FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype = 'edw2_build_status' AND is_running = 1 AND completed_currentbuild=0			
		SET	@message = 'edw2_master started at ' + CONVERT(VARCHAR(20),@start_datetime,120) + ' , sources include ' + @process + '.';
	END

	IF @mode = 'OnProcess'
	BEGIN
		SELECT	@source_key= source_key,@buildgroup=configurationtype,@process=configurationpath,@start_datetime=start_datetime 
		FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype != 'edw2_build_status' AND is_running = 1 AND isnull(completed_currentbuild,0)=0

		SET	@message = CASE	WHEN @source_key = 0 AND @buildgroup ='group_name'	THEN 'edw2: ref_loads in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
									WHEN @source_key = 0 AND @buildgroup ='task_name'	THEN 'edw2: etl_source in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
									WHEN @source_key!= 0 AND @buildgroup ='group_name'	THEN 'edw2: stage_source in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
								END
	END
    
	IF @mode = 'OnFinish'
	BEGIN
		SELECT	@process=configuredvalue, @start_datetime=end_datetime 
		FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype = 'edw2_build_status' AND completed_currentbuild=1
		SET	@message = 'edw2_master completed at ' + CONVERT(VARCHAR(20),@start_datetime,120) + ' , sources include ' + @process + '.'
	END

	SELECT ISNULL(@message,'No Message')

 END
