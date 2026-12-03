-- Database: ETL
-- Schema: dbo
-- Procedure: load_etl_group

 
CREATE PROCEDURE [dbo].[load_etl_group]
    @ps_group_name VARCHAR(100)
AS /*
 *	Name:		load_etl_group
 *	Author:		Neil Reilly
 *	Date:		2010-10-07
 *	Description: Used to manage any load logged in the etl_controller table.
 *	Revision:	
 */ 
 
    BEGIN
        SET NOCOUNT ON

        DECLARE load_sproc_name CURSOR FOR
        SELECT  process_name , destination_database   , source_database     
        FROM    dbo.etl_controller
        WHERE   1=1 
        AND Active = 'Y'
        AND group_name = @ps_group_name
        ORDER BY process_sequence_number
		
        DECLARE @vs_execstr NVARCHAR(200)

        DECLARE @vs_process_name VARCHAR(100)
        DECLARE @vs_destination_database VARCHAR(100)
		DECLARE @vs_source_database VARCHAR(100)

        OPEN load_sproc_name
        FETCH load_sproc_name INTO @vs_process_name , @vs_destination_database ,@vs_source_database
        IF ( @@FETCH_STATUS <> 0 ) -- No active processes
            BEGIN
                CLOSE load_sproc_name
                DEALLOCATE load_sproc_name
                PRINT 'No active processes'
                RETURN -1
            END
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN
                SET @vs_execstr = @vs_source_database + '.'+@vs_process_name 
                PRINT @vs_execstr 
                EXEC sp_executesql @vs_execstr
                FETCH load_sproc_name INTO @vs_process_name , @vs_destination_database ,@vs_source_database
            END
        CLOSE load_sproc_name
        DEALLOCATE load_sproc_name
        RETURN 0
    END
