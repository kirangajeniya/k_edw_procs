-- Database: ETL
-- Schema: dbo
-- Procedure: generate_all_incremental_load_tables


CREATE PROCEDURE [dbo].generate_all_incremental_load_tables
    (
      @ps_source_system VARCHAR(50)
    )
AS 
    BEGIN           
  
        DECLARE @ps_table_name VARCHAR(128)             
        DECLARE cursor_tables CURSOR
        FOR
            SELECT DISTINCT
                    table_name AS target_table_name
            FROM    dbo.src_table_metadata
            WHERE   source_system = @ps_source_system        
  
        OPEN cursor_tables          
  
        FETCH NEXT           
FROM cursor_tables           
INTO @ps_table_name          
  
  
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN          
  
                PRINT 'creating AW_STG table ' + @ps_table_name  
                EXEC etl.dbo.generate_stg_table_script @p_source_system = @ps_source_system,
                    @p_schema_name = @ps_source_system,
                    @p_tablename = @ps_table_name, @p_execute = 1          
  
                PRINT 'creating AW_SRC table ' + @ps_table_name  
                EXEC etl.dbo.generate_src_table_script @p_source_system = @ps_source_system,
                    @p_schema_name = @ps_source_system,
                    @p_tablename = @ps_table_name, @p_execute = 1          
  
                FETCH NEXT           
FROM cursor_tables           
INTO @ps_table_name           
  
            END          
  
        CLOSE cursor_tables          
        DEALLOCATE cursor_tables          
  
    END
    
