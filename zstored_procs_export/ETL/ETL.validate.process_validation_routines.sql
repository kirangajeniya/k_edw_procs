-- Database: ETL
-- Schema: validate
-- Procedure: process_validation_routines

CREATE PROC validate.process_validation_routines
AS 
    BEGIN 
    
        SET NOCOUNT ON 
        DECLARE @validation_controller_key AS INT ,
            @process_name AS VARCHAR(100) 
        
        DECLARE validation_cursor CURSOR
        FOR
            SELECT  validation_controller_key ,
                    process_name
            FROM    etl.admin.validation_controller
            WHERE   is_validation_due = 1
                    AND is_acitve = 1

        OPEN validation_cursor   
        FETCH NEXT FROM validation_cursor INTO @validation_controller_key,
            @process_name

        WHILE @@FETCH_STATUS = 0 
            BEGIN   
                   
                 
                SET @process_name = 'ETL.' + @process_name   
                
                EXEC (@process_name)
                
                FETCH NEXT FROM validation_cursor INTO @validation_controller_key,
                    @process_name
            END   

        CLOSE validation_cursor   
        DEALLOCATE validation_cursor   
    END
    