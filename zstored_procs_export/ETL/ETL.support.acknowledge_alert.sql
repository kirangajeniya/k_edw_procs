-- Database: ETL
-- Schema: support
-- Procedure: acknowledge_alert

CREATE PROC [support].[acknowledge_alert]
AS 
    BEGIN
    
		SET NOCOUNT ON  
    
        UPDATE  etl.support.etl_alerter_history
        SET     response_datetime = GETDATE()
        WHERE   etl_alerter_history_key = ( SELECT  MAX(etl_alerter_history_key)
                                            FROM    etl.support.etl_alerter_history
                                            WHERE   etl_alerter_key = 2
                                          )
                                  
        UPDATE  etl.support.etl_alerter
        SET     number_of_consecutive_alerts = 0
        WHERE   etl_alerter_key = 2                                   

        SELECT  'Alert Acknowledged - escalation cancelled.' AS result 
    END           