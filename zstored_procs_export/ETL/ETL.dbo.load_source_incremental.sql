-- Database: ETL
-- Schema: dbo
-- Procedure: load_source_incremental

  
--exec dbo.load_source_incremental 'tirs', 'TIRS_STAGE_DATA'
--DROP PROCEDURE   dbo.load_source_incremental 
CREATE PROCEDURE [dbo].[load_source_incremental]
    @p_source_system VARCHAR(50) ,
    @p_group_name VARCHAR(100) = NULL
AS /*  
 * Name:  load_src_incremental  
 * Author:  Neil Reilly  
 * Date:  2010-10-07  
 * Description: Used to manage loads from a source system with the option of a group load or insert only.  
 * Revision:   
 */   
 
    BEGIN  
        SET NOCOUNT ON  
        DECLARE load_sproc_name CURSOR
        FOR
            SELECT  destination_database + '.' + @p_source_system + '.'
                    + process_name AS process_name ,
                    destination_table
            FROM    dbo.etl_controller
            WHERE   1 = 1
                    AND Active = 'y'
                    AND source_system = @p_source_system
                    AND group_name = ISNULL(@p_group_name, group_name)
            ORDER BY process_sequence_number  
    
        DECLARE @v_execstr NVARCHAR(200)  
  
        DECLARE @v_process_name VARCHAR(100)  
        DECLARE @v_destination_table VARCHAR(100)  
  
        OPEN load_sproc_name  
        FETCH load_sproc_name INTO @v_process_name, @v_destination_table   
        IF ( @@FETCH_STATUS <> 0 ) -- No active load sprocs  
            BEGIN  
                CLOSE load_sproc_name  
                DEALLOCATE load_sproc_name  
                PRINT 'No active load sprocs'  
                RETURN -1  
            END  
  
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN  
                SET @v_execstr = @v_process_name   
                PRINT @v_execstr   
                EXEC sp_executesql @v_execstr  
                FETCH load_sproc_name INTO @v_process_name,
                    @v_destination_table  
            END  
        CLOSE load_sproc_name  
        DEALLOCATE load_sproc_name  
        RETURN 0  
    END  
