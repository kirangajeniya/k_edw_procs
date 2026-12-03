-- Database: ETL
-- Schema: dbo
-- Procedure: usp_update_etl_run_control_edw2


CREATE PROCEDURE dbo.usp_update_etl_run_control_edw2 
(@source_key VARCHAR(20) ,
 @pre_execute_flag INT ,
 @task_name VARCHAR(100)
)
AS 
BEGIN 

--@pre_execute_flag = 1 (start)
--@pre_execute_flag = 0 (end)
--@pre_execute_flag = -1 (error)

--edw2_master log update--
IF	(@task_name = 'edw2_master' AND @pre_execute_flag = 1)
	BEGIN
	UPDATE	etl..etl_run_control_edw2
			SET		start_datetime = GETDATE() ,
					end_datetime = NULL ,
					is_running = 1,
					completed_currentbuild = 0,
					is_error = 0
			WHERE	source_key = -1
					
	END

ELSE IF	(@task_name = 'edw2_master' AND @pre_execute_flag = 0)
	BEGIN
	UPDATE	etl..etl_run_control_edw2
			SET		end_datetime = GETDATE() ,
					is_running = 0,
					completed_currentbuild = 1,
					is_error = 0
			WHERE	source_key = -1

	END	

--edw2 individual tasks update--	
ELSE IF	(@pre_execute_flag = 1)
	BEGIN
			UPDATE	etl..etl_run_control_edw2
			SET		start_datetime = GETDATE() ,
					end_datetime = NULL ,
					is_running = 1,
					completed_currentbuild = 0 ,
					is_error = 0
			WHERE	ConfigurationType in ('group_name','task_name')
					AND Configurationpath = @task_name
					AND source_key= @source_key
					AND (CASE	WHEN @source_key > 0 THEN include_in_build
								ELSE (SELECT COUNT(1) FROM etl.dbo.etl_configuration_edw2 WITH(NOLOCK) WHERE RunControlLink = @task_name AND ConfiguredValue='FALSE') END 
						)=1	
	END
ELSE 
	BEGIN	
			UPDATE	etl..etl_run_control_edw2
			SET		end_datetime = GETDATE() ,
					is_running = 0,
					completed_currentbuild = 1,
					is_error = 0
			WHERE	ConfigurationType in ('group_name','task_name')
					AND Configurationpath = @task_name
					AND source_key= @source_key
					AND (CASE	WHEN @source_key > 0 THEN include_in_build
								ELSE (SELECT COUNT(1) FROM etl.dbo.etl_configuration_edw2 WITH(NOLOCK) WHERE RunControlLink = @task_name AND ConfiguredValue='FALSE') END 
						)=1
	END

-----------update error----------
IF (@pre_execute_flag = -1)
BEGIN
			UPDATE	etl..etl_run_control_edw2
			SET		end_datetime = GETDATE() ,
					is_running = 0,
					completed_currentbuild = 0,
					is_error = 1
			WHERE	
					Configurationpath = 'edw2_master';

			UPDATE	etl..etl_run_control_edw2
			SET		end_datetime = GETDATE() ,
					is_running = 0,
					completed_currentbuild = 0,
					is_error = 1
			WHERE	
					Configurationpath != 'edw2_master'
					AND is_running = 1
					AND start_datetime IS NOT NULL
					AND end_datetime IS NULL
					AND include_in_build = 1;
END
--------------------------------
END
