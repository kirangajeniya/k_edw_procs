-- Database: ETL
-- Schema: dbo
-- Procedure: usp_get_next_run_status

CREATE PROC [dbo].[usp_get_next_run_status]
    (
      @ps_process_name VARCHAR(100)
    )
AS 
    SELECT CAST(CASE WHEN dbo.get_last_processed_event_id(@ps_process_name) < dbo.get_day_key(GETDATE())
                      THEN 1
                      ELSE 0
                 END AS BIT) AS run_now
				 ,
				 etl.dbo.get_day_key(GETDATE()) 

