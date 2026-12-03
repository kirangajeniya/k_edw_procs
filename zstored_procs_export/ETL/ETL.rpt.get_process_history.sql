-- Database: ETL
-- Schema: rpt
-- Procedure: get_process_history

CREATE PROC rpt.get_process_history
    (
      @ps_process_name AS VARCHAR(128)
    )
AS 
    BEGIN
        SELECT  current_load.table_name ,
                ( execute_time / 1000 )  AS execute_time ,
                start_time ,
                DATEADD(millisecond, execute_time, start_time) AS end_time,
                dbo.fn_Get_Duration(start_time,DATEADD(millisecond, execute_time, start_time)) AS duration
        FROM    etl.audit.isql_etl_log current_load
        WHERE   table_name = @ps_process_name
                AND execute_time IS NOT NULL
    END
    