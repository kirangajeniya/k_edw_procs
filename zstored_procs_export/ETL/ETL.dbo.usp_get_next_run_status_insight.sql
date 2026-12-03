-- Database: ETL
-- Schema: dbo
-- Procedure: usp_get_next_run_status_insight


--exec etl.[dbo].[usp_get_next_run_status_insight] @ps_process_name = 'openbox_source_data_extract', @ps_source_name = 'OPENBOX'

CREATE PROCEDURE [dbo].[usp_get_next_run_status_insight]
    (
      @ps_process_name VARCHAR(100),
      @ps_source_name VARCHAR(10) 
    )
AS

	/*****************************************************************************
	**		Name:	dbo.usp_get_next_run_status_insight
	**		Desc:	This proc is called by package 'insight OB load'.
	**          It is used to ensure that the source tables are loaded only once a day,
	**          even if the job (which calls the package) is run multiple times.
	**          This limitation can be overriden by entering a date key for a date in
	**          the past in the max_processed_event_id column of etl_controller for 
	**          the process/source in question.
	**          
	**          This proc returns two values:
	**          run_now - a bit representing a boolean value.
	**                    1 indicates true, meaning that the process for the source passed as parameters
	**                    has not run today.
	**                    0 indicates false, the process has already run today.
	**          TodayDateKey - The date key for the current date.
	**
	**
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  03/25/15	  Robert Mc Gonigle  Initial development.
	**                                   AccuRev #1344. INC0192800, CCB #4878.
	******************************************************************************/
	
    SELECT CASE WHEN ISNULL((dbo.get_last_processed_event_id_insight(@ps_process_name, @ps_source_name)), 0) < dbo.get_day_key(GETDATE())
                      THEN 1
                      ELSE 0
                 END AS run_now
				 ,
				 etl.dbo.get_day_key(GETDATE()) AS TodayDateKey

