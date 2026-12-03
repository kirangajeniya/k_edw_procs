-- Database: ETL
-- Schema: dbo
-- Procedure: usp_Slack_Edw_buildstatus2


CREATE PROCEDURE [dbo].[usp_slack_edw_buildstatus2] 
(@status AS INT = 0)
AS

BEGIN
SET NOCOUNT ON; 
   
    DECLARE @source_key INT ,
			@buildgroup	VARCHAR(100),
			@process	VARCHAR(100),
			@start_datetime DATETIME,
			@slack_message VARCHAR(1000)
	
	IF EXISTS ( SELECT  1 FROM etl.dbo.etl_run_control_edw2 WHERE ConfigurationType='edw2_build_status' AND is_running=1 )
	BEGIN

			SELECT	@process=configuredvalue, @start_datetime=start_datetime 
			FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype = 'edw2_build_status' AND is_running = 1 AND completed_currentbuild=0
			
			IF (DATEDIFF(MINUTE,@start_datetime,GETDATE()) < 10)
			--run only once during the package kick off, where start_datetime is within 10 mins
				BEGIN
					SET	@slack_message = 'edw2_master started at ' + CONVERT(VARCHAR(20),@start_datetime,120) + ' , sources include ' + @process + '.';
				END
            
			ELSE 
				BEGIN
					SELECT	@source_key= source_key,@buildgroup=configurationtype,@process=configurationpath,@start_datetime=start_datetime 
					FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype != 'edw2_build_status' AND is_running = 1 AND isnull(completed_currentbuild,0)=0

					SET	@slack_message = CASE	WHEN @source_key = 0 AND @buildgroup ='group_name'	THEN 'edw2: ref_loads in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
												WHEN @source_key = 0 AND @buildgroup ='task_name'	THEN 'edw2: etl_source in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
												WHEN @source_key!= 0 AND @buildgroup ='group_name'	THEN 'edw2: stage_source in progress, ' + @process + ' is running since ' + CONVERT(VARCHAR(20),@start_datetime,120)
										 END
				END
	END
	
	IF (@status = 1) --i.e completed
	BEGIN
			SELECT	@process=configuredvalue, @start_datetime=end_datetime 
			FROM	etl.dbo.etl_run_control_edw2 WHERE Configurationtype = 'edw2_build_status' AND completed_currentbuild=1
			SET	@slack_message = 'edw2_master completed at ' + CONVERT(VARCHAR(20),@start_datetime,120) + ' , sources include ' + @process + '.'
	END
	ELSE IF (@status= -1) --i.e. error
	BEGIN	
			SELECT	@process=configurationpath
			FROM	etl.dbo.etl_run_control_edw2 WHERE source_key>=0 AND is_running = 1 AND isnull(completed_currentbuild,0)=0

			SET	@slack_message = 'edw2_master failed at ' + @process + '.'
	END
    
	SELECT ISNULL(@slack_message,'No Message')

 END
