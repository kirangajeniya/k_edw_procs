-- Database: ETL
-- Schema: dbo
-- Procedure: usp_get_group_status

CREATE PROC [dbo].[usp_get_group_status]
    (
      @ps_group_name VARCHAR(100)
    )
AS 
    SELECT  CASE WHEN dbo.get_day_key(MIN(data_datetime)) = dbo.get_day_key(GETDATE()) THEN 0
                 ELSE 1
            END
    FROM    etl.dbo.etl_controller
    WHERE   is_active = 1
            AND group_name = @ps_group_name