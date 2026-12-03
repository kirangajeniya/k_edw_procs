-- Database: AW_STG
-- Schema: dbo
-- Procedure: truncate_stg_table

        
CREATE PROCEDURE [dbo].[truncate_stg_table] --'tirs' 
(@ps_source_system VARCHAR(128) )
AS         
    BEGIN         
           
        DECLARE @p_table_name VARCHAR(128)           
        DECLARE cursor_tables CURSOR
        FOR
            SELECT DISTINCT
                    destination_table AS table_name
            FROM    etl.dbo.etl_controller
            WHERE   1 = 1
                    AND source_system = @ps_source_system AND group_name = @ps_source_system+ '_DATA_STAGE'
                    AND process_type = 'STAGE'
                    AND error_number = 0  
                    
        OPEN cursor_tables        
        
        FETCH  NEXT         
  FROM  cursor_tables         
  INTO  @p_table_name        
        
        
        WHILE ( @@FETCH_STATUS = 0 )         
            BEGIN        
                
                EXEC ('TRUNCATE TABLE ' + @p_table_name)
                
                FETCH NEXT         
    FROM  cursor_tables         
   INTO  @p_table_name         
                   
            END        
        
        CLOSE cursor_tables        
        DEALLOCATE cursor_tables        
        
    END