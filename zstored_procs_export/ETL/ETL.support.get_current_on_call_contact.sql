-- Database: ETL
-- Schema: support
-- Procedure: get_current_on_call_contact


CREATE PROC [support].[get_current_on_call_contact]
AS 
    BEGIN
	
        SELECT  c.contact_key ,
                contact_email ,
                contact_name
        FROM    etl.support.on_call_schedule s
                INNER JOIN support.contact c ON s.contact_key = c.contact_key
        WHERE   s.period_start_datetime <= GETDATE()
                AND s.period_end_datetime > GETDATE()
	
    END

