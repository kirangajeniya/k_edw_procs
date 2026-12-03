-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: truncate_schema


CREATE PROCEDURE dbo.truncate_schema (@ps_schema_name VARCHAR(20) )
AS
    SET NOCOUNT ON;
	
   /*
 *	Name:		dbo.truncate_schema
 *	Author:		Neil Reilly
 *	Date:		2012-11-09
 *	Description: Truncates all tables in a given schema
 *	Revision:	
 */ 
 
    BEGIN
        SET NOCOUNT ON

        DECLARE csr_table_name CURSOR FOR
       
		SELECT t.NAME AS table_name FROM sys.tables t INNER JOIN sys.schemas s ON	t.schema_id = s.schema_id WHERE t.type = 'U'  AND s.name = @ps_schema_name
				
        DECLARE @vs_execstr NVARCHAR(200)

        DECLARE @vs_table_name VARCHAR(100)
        
        OPEN csr_table_name
        FETCH csr_table_name INTO @vs_table_name 
        IF ( @@FETCH_STATUS <> 0 ) -- No active processes
            BEGIN
                CLOSE csr_table_name
                DEALLOCATE csr_table_name
                PRINT 'No tables found'
                RETURN -1
            END
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN
                SET @vs_execstr = 'TRUNCATE TABLE ' + @ps_schema_name + '.' + @vs_table_name  
                PRINT @vs_execstr 
                EXEC sp_executesql @vs_execstr
                FETCH csr_table_name INTO @vs_table_name
            END
        CLOSE csr_table_name
        DEALLOCATE csr_table_name
        RETURN 0
    END