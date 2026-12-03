-- Database: ETL
-- Schema: rpt
-- Procedure: where_is_the_build_2


CREATE  PROC	rpt.where_is_the_build_2
AS
BEGIN

--fetch build information
DECLARE	@source_list VARCHAR(30) ,
		@is_running BIT ,
		@source_key varchar(2) 

SELECT @is_running = is_running, @source_list = ConfiguredValue FROM etl.dbo.etl_run_control_edw2 WITH(NOLOCK) WHERE ConfigurationType = 'edw2_build_status' ;

			--Display edw2 build status
			SELECT	'edw2 master job' AS load_group,
					ConfiguredValue AS source_key,
					(start_datetime) AS starttime,
					(end_datetime) AS endtime,
					DATEDIFF(MINUTE, start_datetime, end_datetime) AS executiontime,
					CASE WHEN ISNULL(is_error,0) = 1 THEN 'Failed' 
						 WHEN ISNULL(is_error,0) = 0 AND ISNULL(is_running,0) =1 THEN 'Inprogress' 
						 WHEN ISNULL(is_error,0) = 0 AND ISNULL(is_running,0) = 0 THEN 'Completed' END AS buildstatus ,
					CAST(start_datetime AS DATE) AS builddate
			FROM	ETL.dbo.etl_run_control_edw2 WITH(NOLOCK)
			WHERE	source_key = -1


			--Display each of the edw2 tasks in the same sequence of the build
			SELECT list.load_group,
                   list.source_key,
                   list.ConfigurationPath,
                   list.starttime,
                   list.endtime,
                   list.executiontime,
                   list.group_sequence,
                   list.is_running 
			FROM 
			(
			SELECT '1.staging load' AS load_group,
				   CASE WHEN r.source_key <= 0 THEN 'Common' ELSE CAST(r.source_key AS VARCHAR(10)) END AS source_key,
				   r.ConfigurationPath,
				   MIN(r.start_datetime) AS starttime,
				   MAX(r.end_datetime) AS endtime,
				   DATEDIFF(MINUTE, (MIN(r.start_datetime)), (MAX(r.end_datetime))) AS executiontime,
				   r.group_sequence,
				   r.is_running
			FROM   ETL.dbo.etl_run_control_edw2 r WITH(NOLOCK)
				   INNER JOIN etl.dbo.etl_configuration_edw2 c ON c.RunControlLink = 'stage_source' AND c.ConfiguredValue = 'FALSE'
			WHERE  r.source_key NOT IN ( -1, 0 )
				   AND r.include_in_build = 1
				   AND CHARINDEX(CAST(r.source_key as VARCHAR(2)),@source_list) > 0
			GROUP BY r.source_key,
					 r.ConfigurationPath,
					 r.group_sequence,
					 r.is_running

			UNION ALL

			SELECT	'2.ref load' AS load_group,
					CASE WHEN r.source_key <= 0 THEN 'Common' ELSE CAST(r.source_key AS VARCHAR(10)) END	 AS source_key,
					r.ConfigurationPath,
					MIN(r.start_datetime) AS starttime,
				    MAX(r.end_datetime) AS endtime,
					DATEDIFF(MINUTE, (MIN(r.start_datetime)), (MAX(r.end_datetime))) AS executiontime,
					r.group_sequence,
					r.is_running
			FROM	ETL.dbo.etl_run_control_edw2 r WITH(NOLOCK)
					INNER JOIN etl.dbo.etl_configuration_edw2 c ON c.RunControlLink = r.ConfigurationPath AND c.ConfiguredValue = 'FALSE'
			WHERE	r.source_key = 0
					AND r.ConfigurationType = 'group_name'
			GROUP BY r.source_key,
					 r.ConfigurationPath,
					 r.group_sequence,
					 r.is_running

			UNION ALL

			SELECT	'3.mpd & rs load' AS load_group,
					CASE WHEN r.source_key <= 0 THEN 'Common' ELSE CAST(r.source_key AS VARCHAR(10)) END	 AS source_key,
					r.ConfigurationPath,
					MIN(r.start_datetime) AS starttime,
					MAX(r.end_datetime) AS endtime,
					DATEDIFF(MINUTE, (MIN(r.start_datetime)), (MAX(r.end_datetime))) AS executiontime,
					r.group_sequence,
					r.is_running
			FROM	ETL.dbo.etl_run_control_edw2 r WITH(NOLOCK)
					INNER JOIN etl.dbo.etl_configuration_edw2 c ON c.RunControlLink = r.ConfigurationPath AND c.ConfiguredValue = 'FALSE'
			WHERE	r.source_key = 0
					AND r.ConfigurationType = 'task_name'
					AND r.ConfigurationPath != 'MP ATT update'
			GROUP BY r.source_key,
					 r.ConfigurationPath,
					 r.group_sequence,
					 r.is_running

			UNION ALL	

			SELECT	'4.mp att update' AS load_group,
					CASE WHEN r.source_key <= 0 THEN 'Common' ELSE CAST(r.source_key AS VARCHAR(10)) END	 AS source_key,
					r.ConfigurationPath,
					MIN(r.start_datetime) AS starttime,
					MAX(r.end_datetime) AS endtime,
					DATEDIFF(MINUTE, (MIN(r.start_datetime)), (MAX(r.end_datetime))) AS executiontime,
					r.group_sequence,
					r.is_running
			FROM	ETL.dbo.etl_run_control_edw2 r WITH(NOLOCK)
					INNER JOIN etl.dbo.etl_configuration_edw2 c ON c.RunControlLink = r.ConfigurationPath AND c.ConfiguredValue = 'FALSE'
			WHERE	r.source_key = 0
					AND r.ConfigurationType = 'task_name'
					AND r.ConfigurationPath = 'MP ATT update'
			GROUP BY r.source_key,
					 r.ConfigurationPath,
					 r.group_sequence,
					 r.is_running
			) list
			ORDER BY
			list.load_group , list.source_key, list.group_sequence

END
