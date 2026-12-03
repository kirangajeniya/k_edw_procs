-- Database: ETL
-- Schema: rpt
-- Procedure: process_performance

/*
SELECT * FROM etl.dbo.etl_controller
WHERE process_name IN ('SSIS.usp_ActiveDirectory_Create_Group_User_Table', 'SSIS.usp_ActiveDirectory_Create_Tables')
*/
--exec rpt.process_performance

CREATE PROC rpt.process_performance
AS 
 /******************************************************************************
	**		Name:	rpt.process_performance
	**		Desc:	This proc provides the data for SSRS report etl.process_performance.
	**          The report is executed by the etl and shows performance
	**          statistics for ETL processes that ran in the last 24 hours.
	**          The object being to highlight any processes with poor performance.
	**
	**		Date:		Author:			   Description:
	**		----------	-----------------  ---------------------------------------
	**		01/07/2015	Robert Mc Gonigle  Initial version.
	**                                   AccuRev 1145, INC0185129, CCB #4603.
	**		06/08/2015	Robert Mc Gonigle  Revised to run every after the etl completes,
	**                                   and to look at processes
	**                                   that ran during the last 24 hours.
  **                                   AccuRev #1477. INC0212718, CCB #5204.
	******************************************************************************/
BEGIN 
    
DECLARE @ProcessWindowInHours INT = -24
        
SET NOCOUNT ON

DECLARE @run_times TABLE (process_name varchar(100), etl_controller_key int, run_time_in_minutes int)

INSERT INTO @run_times
SELECT  e.process_name ,
        e.etl_controller_key ,
        DATEDIFF(SECOND, e.process_start_datetime, e.process_end_datetime) AS run_time_in_minutes
FROM    ETL.dbo.etl_controller e
WHERE   (e.process_end_datetime > DATEADD(HOUR, @ProcessWindowInHours, GETDATE())
        AND e.group_name NOT IN ( 'TIRS_DATA_STAGE', 'TIRS_DATA_LOAD',
                                  'GENIUS_DATA_STAGE', 'GENIUS_DATA_LOAD' )
		)
		--OR e.process_name = 'dbo.usp_DataCleanup'
		AND DATEDIFF(SECOND, e.process_start_datetime, e.process_end_datetime) > 60

IF EXISTS (SELECT TOP 1 1 FROM @run_times)
BEGIN

  SELECT  r.process_name ,
          CAST(run_time_in_minutes / 60 AS VARCHAR(6)) + ':' + right('00' + rtrim(CAST(run_time_in_minutes % 60 AS VARCHAR(6))), 2) AS run_time_in_minutes ,
          CAST(average_run_time_in_minutes / 60 AS VARCHAR(6)) + ':' + right('00' + rtrim(CAST(average_run_time_in_minutes % 60 AS VARCHAR(6))), 2) AS average_in_minutes ,
          CAST(stdev_run_time_in_minutes / 60 AS VARCHAR(8)) + ':' + right('00' + rtrim(CAST(stdev_run_time_in_minutes % 60 AS VARCHAR(8))), 2) AS stdev_in_minutes ,
		  CASE WHEN (average_run_time_in_minutes - (2 * stdev_run_time_in_minutes ))  / 60 <= 0 THEN '0:00' ELSE CAST((average_run_time_in_minutes - (2 * stdev_run_time_in_minutes ))  / 60 AS VARCHAR(6)) + ':' + right('00' + rtrim(CAST((average_run_time_in_minutes - (2 * stdev_run_time_in_minutes ))  % 60 AS VARCHAR(6))), 2) END AS lower_limit ,
		  CAST((average_run_time_in_minutes + (2 * stdev_run_time_in_minutes ))  / 60 AS VARCHAR(6)) + ':' + right('00' + rtrim(CAST((average_run_time_in_minutes + (2 * stdev_run_time_in_minutes ))  % 60 AS VARCHAR(6))), 2) AS upper_limit ,		
		  r.etl_controller_key 
  FROM    @run_times r
          INNER JOIN ( SELECT process_name ,
                              etl_controller_key ,
                              CAST(STDEV(run_time_in_minutes) AS INT) AS stdev_run_time_in_minutes,
							  AVG(run_time_in_minutes) AS average_run_time_in_minutes
                       FROM   ( SELECT    e.process_name ,
                                          e.etl_controller_key ,
                                          DATEDIFF(SECOND,
                                                   MIN(process_start_datetime),
                                                   MAX(process_end_datetime)) AS run_time_in_minutes
                                FROM      ETL.dbo.etl_history eh ( NOLOCK )
                                          INNER JOIN @run_times e ON e.etl_controller_key = eh.etl_controller_key
                                WHERE     eh.process_end_datetime > GETDATE()
                                          - 60
										  AND eh.process_end_datetime < GETDATE()
                                          - 15
                                GROUP BY  e.process_name ,
                                          e.etl_controller_key ,
                                          etl_history_key
                              ) AS averages
                       GROUP BY averages.etl_controller_key ,
                              averages.process_name
                     ) a ON a.etl_controller_key = r.etl_controller_key
  WHERE   r.run_time_in_minutes NOT BETWEEN (average_run_time_in_minutes - ( 2 * stdev_run_time_in_minutes)) AND (average_run_time_in_minutes + ( 2 * stdev_run_time_in_minutes)) 
  ORDER BY -- r.run_time_in_minutes/average_run_time_in_minutes DESC 
  abs(r.run_time_in_minutes) - abs(average_run_time_in_minutes) DESC 

END
ELSE
BEGIN
  -- Raising an error if no results were returned - this should prevent the report being emailed.
  --Unfortunately, it doesn't
  RAISERROR('No results found. Report should not be sent', 16, 1)
  --RETURN
END

END
