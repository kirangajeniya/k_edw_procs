-- Database: ETL
-- Schema: dbo
-- Procedure: generate_src_table_script

      
CREATE PROCEDURE [dbo].[generate_src_table_script]
    (
      @p_source_system VARCHAR(128) = NULL ,
      @p_tablename VARCHAR(128) ,
      @p_schema_name VARCHAR(20) ,
      @p_execute BIT = 0    
    )
AS 
    SET NOCOUNT ON     
    
    DECLARE @v_proc_text VARCHAR(8000) ,
        @v_key_fields VARCHAR(8000) ,
        @v_all_fields VARCHAR(2000) ,
        @v_proc_header VARCHAR(8000) ,
        @v_all_params VARCHAR(2000) ,
        @v_set_clause VARCHAR(2000) ,
        @v_column_name VARCHAR(128) ,
        @v_column_ID SMALLINT ,
        @v_is_primary_key BIT ,
        @v_alternate_type INT ,
        @v_column_length INT ,
        @v_column_precision INT ,
        @v_column_scale INT ,
        @v_is_nullable BIT ,
        @v_is_identity INT ,
        @v_has_identity INT ,
        @v_type_name VARCHAR(128) ,
        @v_default_value VARCHAR(4000) ,
        @CRLF CHAR(2) ,
        @tab CHAR(1) ,
        @TAB2 CHAR(1) ,
        @v_PK_columns VARCHAR(128) ,
        @v_pk_count INT ,
        @v_clustered_on_primary BIT ,
        @v_source_name VARCHAR(128) ,
        @v_table_name VARCHAR(128)    
    
--DECLARE @p_tablename VARCHAR(128),    
--      @p_execute BIT = 0 ,    
--      @p_source_system VARCHAR(128)    
-- SET @p_tablename = 'acct_byline'    
-- SET @p_execute = 0    

    
    SET @v_has_identity = 0    
    SET @tab = CHAR(9)    
    SET @CRLF = CHAR(13) + CHAR(10)    
    SET @v_proc_text = ''    
    SET @v_key_fields = ''    
    SET @v_all_fields = ''    
    SET @v_all_params = ''    
    SET @v_clustered_on_primary = 0     
    
    DECLARE crKeyFields CURSOR
    FOR
        SELECT  *
        FROM    dbo.get_table_column_info(@p_tablename)
        ORDER BY 2    
    
    OPEN crKeyFields    
    
    FETCH NEXT     
	 FROM crKeyFields     
	 INTO @v_source_name, @v_table_name, @v_column_name, @v_column_ID,
        @v_is_primary_key, @v_alternate_type, @v_column_length,
        @v_column_precision, @v_column_scale, @v_is_nullable, @v_is_identity,
        @v_type_name, @v_default_value    
        
    WHILE ( @@FETCH_STATUS = 0 ) 
        BEGIN    
    
            IF ( @v_key_fields <> '' ) 
                SET @v_key_fields = @v_key_fields + ',' + @CRLF     
        
            SET @v_key_fields = @v_key_fields + @tab + @tab + @tab
                + @v_column_name + ' ' + @v_type_name    
                    
            IF ( @v_alternate_type = 2 ) --decimal, numeric    
                SET @v_key_fields = @v_key_fields + '('
                    + CAST(@v_column_precision AS VARCHAR(3)) + ', '
                    + CAST(@v_column_scale AS VARCHAR(3)) + ')'    
    
            ELSE 
                IF ( @v_alternate_type = 1 ) --character and binary    
                    SET @v_key_fields = @v_key_fields + '('
                        + CAST(@v_column_length AS VARCHAR(4)) + ')'    
                  
            FETCH NEXT     
 FROM crKeyFields     
 INTO @v_source_name, @v_table_name, @v_column_name, @v_column_ID,
                @v_is_primary_key, @v_alternate_type, @v_column_length,
                @v_column_precision, @v_column_scale, @v_is_nullable,
                @v_is_identity, @v_type_name, @v_default_value    
        END    
    
    CLOSE crKeyFields    
    DEALLOCATE crKeyFields    
    
    SET @v_proc_header = ''    
    
    SET @v_proc_header = @v_proc_header + 'USE AW_SRC' + @CRLF     
    
    SET @v_proc_header = @v_proc_header + 'SET ANSI_NULLS ON' + @CRLF     
    
    SET @v_proc_header = @v_proc_header + 'SET QUOTED_IDENTIFIER ON' + @CRLF     
    
    SET @v_proc_header = @v_proc_header + 'SET ANSI_PADDING ON' + @CRLF     
    
    SET @v_proc_header = @v_proc_header + 'IF OBJECT_ID(''' + @p_schema_name
        + '.' + @p_tablename + ''') IS NOT NULL' + @CRLF     
    SET @v_proc_header = @v_proc_header + ' DROP TABLE ' + @p_schema_name
        + '.' + @p_tablename + @CRLF + @CRLF    
        
    SET @v_proc_header = @v_proc_header + '    BEGIN' + @CRLF     
    SET @v_proc_header = @v_proc_header + '        CREATE TABLE '
        + @p_schema_name + '.' + @p_tablename + @CRLF     
    SET @v_proc_header = @v_proc_header + '            (' + @CRLF     
    SET @v_proc_header = @v_proc_header + '            event_id INT NOT NULL'
        + @CRLF     
    SET @v_proc_header = @v_proc_header
        + '                      IDENTITY(1, 1)' + @CRLF     
    IF ( @v_clustered_on_primary = 0 ) 
        SET @v_proc_header = @v_proc_header
            + '                      UNIQUE CLUSTERED ,' + @CRLF     
    ELSE 
        SET @v_proc_header = @v_proc_header + '                      ,'
            + @CRLF    
    SET @v_proc_text = @v_key_fields + ',' + @CRLF     
    SET @v_proc_text = @v_proc_text
        + '            insert_datetime DATETIME DEFAULT GETDATE() ,' + @CRLF     
    SET @v_proc_text = @v_proc_text
        + '            modified_datetime DATETIME NULL ,' + @CRLF    
    SET @v_proc_text = @v_proc_text + '            deleted_from_source BIT '
        + @CRLF    
  
       IF (@p_schema_name = 'genius') 
BEGIN 
    SET @v_proc_text = @v_proc_text
        + '            ,tmstmp DATETIME' + @CRLF       
END
          
    SET @v_proc_text = @v_proc_text + @tab + ')' + @CRLF    
    SET @v_proc_text = @v_proc_text + @tab + 'ON [PRIMARY]' + @CRLF    
    SET @v_proc_text = @v_proc_text + 'END' + @CRLF    
    
    SET @v_proc_text = @v_proc_header + @v_proc_text    
    
  
    
    IF ( @p_execute = 1 ) 
        BEGIN    
            EXEC(@v_proc_text)    
        END    
    ELSE 
        BEGIN    
            PRINT @v_proc_text    
        END    
