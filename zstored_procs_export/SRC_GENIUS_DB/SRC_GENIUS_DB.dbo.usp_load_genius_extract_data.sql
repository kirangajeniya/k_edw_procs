-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: usp_load_genius_extract_data


CREATE PROCEDURE dbo.usp_load_genius_extract_data
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 


        DECLARE @v_proc_text VARCHAR(8000) ,
            @v_key_fields VARCHAR(8000) ,
            @v_all_fields VARCHAR(8000) ,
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
            @v_table_name VARCHAR(128) ,
            @p_schema_name VARCHAR(100);
    
        DECLARE --@ps_table_name VARCHAR(128),    
            @p_execute BIT = 0 ,
            @p_source_system VARCHAR(128);   

        DECLARE @ps_table_name VARCHAR(128);               
        DECLARE cursor_tables CURSOR
        FOR
            SELECT  DISTINCT
                    t.name
            FROM    AW_SRC.sys.columns c
                    INNER JOIN AW_SRC.sys.tables t ON c.object_id = t.object_id
            WHERE   schema_id = 13
                    AND t.name NOT IN ( 'ZKLGDF00', 'ZUIEDF00', 'ZUIFDF00' );
                    --AND t.name != 'ZKLGDF00'

        OPEN cursor_tables;            
    
        FETCH NEXT             
FROM cursor_tables             
INTO @ps_table_name;            
    
    
        WHILE ( @@FETCH_STATUS = 0 )
            BEGIN            
    
	   
                --SET @ps_table_name = 'ZKLGDF00'    
                SET @p_execute = 1;   
                SET @p_schema_name = 'AW_SRC.genius_extract';
    
                SET @v_has_identity = 0;    
                SET @tab = CHAR(9);    
                SET @CRLF = CHAR(13) + CHAR(10);    
                SET @v_proc_text = '';    
                SET @v_key_fields = '';    
                SET @v_all_fields = '';    
                SET @v_all_params = '';    
                SET @v_clustered_on_primary = 0;     
    
                DECLARE crKeyFields CURSOR
                FOR
                    SELECT  *
                    FROM    ETL.dbo.get_table_column_info(@ps_table_name)
                    ORDER BY 2;    
    
                OPEN crKeyFields;    
    
                FETCH NEXT     
	 FROM crKeyFields     
	 INTO @v_source_name, @v_table_name, @v_column_name, @v_column_ID,
                    @v_is_primary_key, @v_alternate_type, @v_column_length,
                    @v_column_precision, @v_column_scale, @v_is_nullable,
                    @v_is_identity, @v_type_name, @v_default_value;    
        
                WHILE ( @@FETCH_STATUS = 0 )
                    BEGIN    
    
                        IF ( @v_key_fields <> '' )
                            SET @v_key_fields = @v_key_fields + ',' + @CRLF;     
        
                        SET @v_key_fields = @v_key_fields + @tab + @tab + @tab
                            + @v_column_name;    
                    
            --IF ( @v_alternate_type = 2 ) --decimal, numeric    
            --    SET @v_key_fields = @v_key_fields + '('
            --        + CAST(@v_column_precision AS VARCHAR(3)) + ', '
            --        + CAST(@v_column_scale AS VARCHAR(3)) + ')'    
    
            --ELSE 
            --    IF ( @v_alternate_type = 1 ) --character and binary    
            --        SET @v_key_fields = @v_key_fields + '('
            --            + CAST(@v_column_length AS VARCHAR(4)) + ')'    
                  
                        FETCH NEXT     
 FROM crKeyFields     
 INTO @v_source_name, @v_table_name, @v_column_name, @v_column_ID,
                            @v_is_primary_key, @v_alternate_type,
                            @v_column_length, @v_column_precision,
                            @v_column_scale, @v_is_nullable, @v_is_identity,
                            @v_type_name, @v_default_value;    
                    END;    
    
                CLOSE crKeyFields;    
                DEALLOCATE crKeyFields;    
    
                PRINT @ps_table_name;

                SET @v_proc_header = '';    
    
    
                SET @v_proc_header = @v_proc_header
                    + ' truncate table src_genius_db.dbo.' + @ps_table_name
                    + @CRLF + '       insert into ' + 'src_genius_db.dbo.'
                    + @ps_table_name + @CRLF;     
                SET @v_proc_header = @v_proc_header + '            (' + @CRLF;  
                SET @v_proc_text = @v_key_fields + @CRLF;     
          
                SET @v_proc_text = @v_proc_text + @tab + ')' + @CRLF;    
                SET @v_proc_text = @v_proc_text + @tab + ' SELECT ' + @CRLF;    

                SET @v_proc_text = @v_proc_text + @v_key_fields + ' FROM '
                    + @p_schema_name + '.' + @ps_table_name;
		
		  
	
                SET @v_proc_text = @v_proc_header + @v_proc_text;    
    
  
    
                IF ( @p_execute = 1 )
                    BEGIN    
                        EXEC(@v_proc_text);    
                    END;    
                ELSE
                    BEGIN    
                        PRINT @v_proc_text;    
                    END;    



                FETCH NEXT             
FROM cursor_tables             
INTO @ps_table_name;             
    
            END;            
    
        CLOSE cursor_tables;            
        DEALLOCATE cursor_tables;            

        TRUNCATE TABLE SRC_GENIUS_DB.dbo.ZKLGDF00;    

        INSERT  INTO SRC_GENIUS_DB..ZKLGDF00
                ( LGLGSG ,
                  LGFANO ,
                  LGFBCD ,
                  LGF3CD ,
                  LGDTDT ,
                  LGLGTM ,
                  LGLGF1 ,
                  LGLGF2 ,
                  LGLGF3 ,
                  LGLGF4 ,
                  LGCUSR ,
                  LGCJOB ,
                  LGCJON
                )
                SELECT  LGLGSG ,
                        LGFANO ,
                        LGFBCD ,
                        LGF3CD ,
                        LGDTDT ,
                        LGLGTM ,
                        LGLGF1 ,
                        LGLGF2 ,
                        LGLGF3 ,
                        LGLGF4 ,
                        LGCUSR ,
                        LGCJOB ,
                        LGCJON
                FROM    AW_SRC.genius_extract.ZKLGDF00; 

        TRUNCATE TABLE SRC_GENIUS_DB.dbo.ZUIEDF00;

        INSERT  INTO SRC_GENIUS_DB.dbo.ZUIEDF00
                SELECT  *
                FROM    AW_SRC.genius_extract.ZUIEDF00;

        TRUNCATE TABLE SRC_GENIUS_DB.dbo.ZUIFDF00;

        INSERT  INTO SRC_GENIUS_DB.dbo.ZUIFDF00
                SELECT  *
                FROM    AW_SRC.genius_extract.ZUIFDF00;						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	


