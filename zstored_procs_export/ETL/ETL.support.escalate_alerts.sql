-- Database: ETL
-- Schema: support
-- Procedure: escalate_alerts

    CREATE PROC [support].[escalate_alerts]
    AS 
        BEGIN 
    
			SET NOCOUNT ON 
			
            DECLARE @etl_alerter_key AS INT ,
                @job_name AS VARCHAR(100) ,
                @vdt_response_datetime AS DATETIME
        
            DECLARE alert_cursor CURSOR
            FOR
                SELECT  etl_alerter_key ,
                        job_name
                FROM    etl.support.etl_alerter
                WHERE   number_of_consecutive_alerts > 0 and number_of_consecutive_alerts < 2 

            OPEN alert_cursor   
            FETCH NEXT FROM alert_cursor INTO @etl_alerter_key, @job_name

            WHILE @@FETCH_STATUS = 0 
                BEGIN   
           
                    SET @vdt_response_datetime = NULL
                    SELECT  @vdt_response_datetime = --MAX(ISNULL(
                    response_datetime--,
                                                       --       GETDATE() - 2))
                    FROM    support.etl_alerter_history
                    WHERE   etl_alerter_key = @etl_alerter_key
           
                    IF EXISTS ( SELECT  1
                                FROM    ( SELECT    CASE WHEN @vdt_response_datetime IS NOT NULL
                                                              AND @vdt_response_datetime > last_alert_datetime
                                                         THEN -1
                                                         ELSE DATEDIFF(MINUTE,
                                                              last_alert_datetime,
                                                              GETDATE())
                                                    END AS last_alert ,
                                            --(
                                                    alert_interval --* ( number_of_consecutive_alerts
                                              --    + 1 ) ) 
                                                  AS next_alert
                                          FROM      etl.support.etl_alerter
                                          WHERE     etl_alerter_key = @etl_alerter_key
                                                    AND number_of_consecutive_alerts <= 3
                                        ) a
                                WHERE   next_alert < last_alert ) 
                        BEGIN
                    
                            PRINT @job_name        
                            EXEC support.fire_alert_email @ps_job_name = @job_name                 	
                  	
                        END         
			
				
                    FETCH NEXT FROM alert_cursor INTO @etl_alerter_key,
                        @job_name
                END   

            CLOSE alert_cursor   
            DEALLOCATE alert_cursor   
        END
    