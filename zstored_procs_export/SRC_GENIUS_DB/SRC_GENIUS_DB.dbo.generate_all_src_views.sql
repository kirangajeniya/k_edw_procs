-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: generate_all_src_views

--BEGIN TRANSACTION

--ROLLBACK
CREATE PROCEDURE [dbo].[generate_all_src_views]
AS 
    BEGIN         

        DECLARE @ps_table_name VARCHAR(128)           
        DECLARE cursor_tables CURSOR
        FOR
            SELECT DISTINCT
                    LEFT(TableName, LEN(TableName) - 3) AS tablename
            FROM    etl.admin.DataImportSQLTables
            WHERE   PackageID = 17 

        OPEN cursor_tables        

        FETCH NEXT         
FROM cursor_tables         
INTO @ps_table_name        


        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN        

                --PRINT 'creating tirs view ' + @ps_table_name
                --EXEC SRC_TIRS_DB.dbo.generate_view_script 
                --    @p_schema_name = 'tirs', @p_viewname = @ps_table_name,
                --    @p_execute = 1      
                PRINT 'creating genius realtime view ' + @ps_table_name
                --EXEC SRC_GENIUS_DB.dbo.generate_realtime_view_script 
                EXEC SRC_GENIUS_DB.dbo.generate_architecture_view_script
                @p_schema_name = 'rt',
                    @p_viewname = @ps_table_name, @p_execute = 1                               

                FETCH NEXT         
				FROM cursor_tables         
				INTO @ps_table_name         

            END        

        CLOSE cursor_tables        
        DEALLOCATE cursor_tables        

    END
    
