-- Database: ETL
-- Schema: support
-- Procedure: send_alert


CREATE PROCEDURE support.send_alert
    (
      @ps_alert_name VARCHAR(100)
    )
AS 
    BEGIN

        UPDATE  etl.support.etl_alerter
        SET     schedule_override = 1
        WHERE   job_name = @ps_alert_name

    END 
