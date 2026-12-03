-- Database: AW_SRC
-- Schema: dbo
-- Procedure: generate_etl_sproc_genius



CREATE PROCEDURE [dbo].[generate_etl_sproc_genius]    
@p_source_table_name VARCHAR(128) ,          
    @p_target_table_name VARCHAR(128) ,          
    @p_source_system VARCHAR(128) ,          
    @p_execute BIT = 0          
AS

--DECLARE @p_source_table_name VARCHAR(128) ,          
--    @p_target_table_name VARCHAR(128) ,          
--    @p_source_system VARCHAR(128) ,          
--    @p_execute BIT = 0          
          
--SET @p_source_table_name = 'CAELVF00'          
--SET @p_target_table_name = 'GENIUS.CAELVF00'          
--SET @p_source_system = 'genius'           
         
          
DECLARE @v_proc_text VARCHAR(MAX) ,
    @v_join_fields VARCHAR(8000) ,
    @v_sproc_name VARCHAR(128) ,
    @v_source_fields VARCHAR(8000) ,
    @v_stg_join_fields VARCHAR(8000) ,
    @v_primary_key_fields VARCHAR(8000) ,
    @v_update_fields VARCHAR(8000) ,
    @v_shared_fields VARCHAR(8000) ,
    @v_column_name VARCHAR(128) ,
    @v_column_id SMALLINT ,
    @v_is_primary_key BIT ,
    @v_alternate_type INT ,
    @v_column_length INT ,
    @v_column_precision INT ,
    @v_column_scale INT ,
    @v_is_nullable BIT ,
    @v_is_identity INT ,
    @v_type_name VARCHAR(128) ,
    @v_default_value VARCHAR(4000) ,
    @v_source_name VARCHAR(128) ,
    @v_table_name VARCHAR(128) ,
    @v_where VARCHAR(50),
    @v_touch CHAR(1),
    @CRLF CHAR(2) ,
    @TAB CHAR(1)

SET @TAB = CHAR(9)
SET @CRLF = CHAR(13) + CHAR(10)

SET @v_proc_text = ''
SET @v_join_fields = ''
SET @v_stg_join_fields = ''
SET @v_shared_fields = ''
SET @v_source_fields = ''
SET @v_primary_key_fields = ''
SET @v_update_fields = ''
SET @v_sproc_name = 'load_' + RIGHT(@p_target_table_name,LEN(@p_target_table_name)-7) 
 
SET @v_proc_text = @v_proc_text
    + 'IF EXISTS(SELECT * FROM sysobjects WHERE name = ''' + @v_sproc_name + ''')' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + 'DROP PROC '+ @p_source_system + '.' + @v_sproc_name + @CRLF
IF @p_execute = 0 
    SET @v_proc_text = @v_proc_text + 'GO' + @CRLF

SET @v_proc_text = @v_proc_text + @CRLF

IF @p_execute = 1 
BEGIN
    EXEC (@v_proc_text)
	SET @v_proc_text = '' 
END    

DECLARE cursor_key_fields CURSOR FOR
SELECT	*
FROM	etl.dbo.get_table_column_info( RIGHT(@p_target_table_name,LEN(@p_target_table_name)-7))
ORDER BY 2

OPEN cursor_key_fields

FETCH 	NEXT 
FROM 	cursor_key_fields 
INTO 	@v_source_name,@v_table_name, @v_column_name, @v_column_ID, @v_is_primary_key, @v_alternate_type, 
			@v_column_length, @v_column_precision, @v_column_scale, @v_is_nullable, 
			@v_is_identity, @v_type_name, @v_default_value
					
WHILE ( @@FETCH_STATUS = 0 ) 
    BEGIN
        IF ( @v_is_identity = 0 ) 
            BEGIN                  

				IF (@v_column_name = 'touch_dt') 
				BEGIN 
				SET @v_where = 'touch_dt'
				END
-- join fields  

                IF ( @v_is_primary_key = 1 ) 
                    BEGIN                   
                        IF ( @v_join_fields <> '' ) 
                            BEGIN
                                SET @v_join_fields = @v_join_fields + ' AND ' 
                            END
                         
                            SET @v_join_fields = @v_join_fields + 'T.'
                                + @v_column_name + ' = ' + 'S.' + @v_column_name
                            
                            IF (@v_column_id % 10 = 0) 
                            SET @v_join_fields = @v_join_fields + @CRLF
                                
                    END
                    
-- secondary join fields  

                IF ( @v_is_primary_key = 1 ) 
                    BEGIN                   
                        IF ( @v_stg_join_fields <> '' ) 
                            BEGIN
                                SET @v_stg_join_fields = @v_stg_join_fields + ' AND ' 
                            END
                         
                            SET @v_stg_join_fields = @v_stg_join_fields + 's1.'
                                + @v_column_name + ' = ' + 's2.' + @v_column_name
                            
                            IF (@v_column_id % 10 = 0) 
                            SET @v_stg_join_fields = @v_stg_join_fields + @CRLF
                                
                    END                    
 
 -- update fields  
                    
                IF ( @v_column_name NOT IN ( 'insert_datetime',
                                           'modified_datetime', 'deleted_from_source' ) ) 
                    BEGIN
                        IF ( @v_update_fields <> '' ) 
                            BEGIN
                                SET @v_update_fields = @v_update_fields + ', '  
                            END				
                        SET @v_update_fields = @v_update_fields + 'T.'
                                + @v_column_name + ' = ' + 'S.' + @v_column_name
                                + ' ' 
                                
                        IF (@v_column_id % 10 = 0) 
                            SET @v_update_fields = @v_update_fields + @CRLF 
                                
                    END
                    
-- shared fields                  
                    
                IF ( @v_column_name NOT IN ( 'insert_datetime',
                                           'modified_datetime', 'deleted_from_source' ) ) 
                    BEGIN
                        IF ( @v_shared_fields <> '' ) 
                            BEGIN
                                SET @v_shared_fields = @v_shared_fields + ', '
                            END				
                        SET @v_shared_fields = @v_shared_fields 
                            + @v_column_name + ' ' 
                        
                        IF (@v_column_id % 10 = 0) 
                            SET @v_shared_fields = @v_shared_fields + @CRLF    
                    END
 
 -- primary key fields
 
                IF ( @v_is_primary_key = 1 ) 
                    BEGIN                          
                        IF ( @v_primary_key_fields <> '' ) 
                            BEGIN
                                SET @v_primary_key_fields = @v_primary_key_fields + ', '
                            END
                        SET @v_primary_key_fields = @v_primary_key_fields + @v_column_name + ' '
                        
                        IF (@v_column_id % 10 = 0) 
                            SET @v_primary_key_fields = @v_primary_key_fields + @CRLF 
                                                        
                    END              
                    
   -- source fields                  
                    
                IF ( @v_column_name NOT IN ( 'insert_datetime',
                                           'modified_datetime', 'deleted_from_source'  ) ) 
                    BEGIN                           
                        IF ( @v_source_fields <> '' ) 
                            BEGIN
                                SET @v_source_fields = @v_source_fields + ', '
                            END
                        SET @v_source_fields = @v_source_fields + 's1.' + @v_column_name + ' '  
                        
                        IF (@v_column_id % 10 = 0) 
                            SET @v_source_fields = @v_source_fields + @CRLF 
                          
                    END         

            END                   

        FETCH 	NEXT 
	FROM 	cursor_key_fields 
INTO 	@v_source_name,@v_table_name, @v_column_name, @v_column_ID, @v_is_primary_key, @v_alternate_type, 
			@v_column_length, @v_column_precision, @v_column_scale, @v_is_nullable, 
			@v_is_identity, @v_type_name, @v_default_value
    END

CLOSE cursor_key_fields
DEALLOCATE cursor_key_fields

-- sets the datetime the modification is made to the record in the target table
--SET @v_update_fields = @v_update_fields + @CRLF + @TAB + ', T.modified_datetime = GETDATE()' 
SET @v_join_fields = RTRIM(@v_join_fields)
IF RIGHT(@v_join_fields, 3) = 'AND' 
SET @v_join_fields = LEFT(@v_join_fields,(LEN(@v_join_fields) - 3))

IF (@v_where IS NULL ) 
BEGIN 
SET @v_where = 'stamp' 
END

SET @p_source_table_name = 'AW_STG.genius.' + @p_source_table_name
SET @p_target_table_name = 'AW_SRC.' + @p_target_table_name

SET @v_proc_text = ''
SET @v_proc_text = @v_proc_text + 'CREATE PROC ' + @p_source_system + '.' + @v_sproc_name + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
    + '/*'
    + @CRLF
SET @v_proc_text = @v_proc_text + '-- Author: '+ @TAB + @TAB + @TAB +'N Reilly' + @CRLF
SET @v_proc_text = @v_proc_text + '-- Date:	' + @TAB + @TAB + CAST(GETDATE() AS CHAR(12))
    + @CRLF
SET @v_proc_text = @v_proc_text 
    + '-- Description: ' + @TAB + 'Loads '
    + @p_target_table_name + @CRLF
SET @v_proc_text = @v_proc_text
    + '*/'
    + @CRLF + @CRLF
SET @v_proc_text = @v_proc_text + 'AS' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'SET NOCOUNT ON' + @CRLF
SET @v_proc_text = @v_proc_text + 'SET XACT_ABORT ON' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'DECLARE @v_process_name VARCHAR(100) ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_source_name VARCHAR(75) ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_last_processed_event_id BIGINT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_max_event_id BIGINT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_checkpoint BIGINT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_process_start_datetime DATETIME ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_process_end_datetime DATETIME ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_rows_processed BIGINT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_data_datetime DATETIME ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_user_message VARCHAR(8000) ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_error INT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_error_severity INT ,' + @CRLF
SET @v_proc_text = @v_proc_text + '@v_error_state INT ' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'SET @v_error = 0' + @CRLF
SET @v_proc_text = @v_proc_text + 'SET @v_process_name = ''' + @v_sproc_name + '''' + @CRLF
SET @v_proc_text = @v_proc_text + 'SET @v_source_name = ''' + @p_source_table_name + '''' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'SET @v_rows_processed = 0'  + @CRLF
SET @v_proc_text = @v_proc_text + 'SET @v_process_start_datetime = CURRENT_TIMESTAMP' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'SELECT  @v_max_event_id = max_processed_event_id' + @CRLF
SET @v_proc_text = @v_proc_text + 'FROM    etl.dbo.etl_controller' + @CRLF
SET @v_proc_text = @v_proc_text + 'WHERE   process_name = @v_process_name' + @CRLF + @CRLF

SET @v_proc_text = @v_proc_text + 'SELECT  @v_data_datetime = data_datetime' + @CRLF
SET @v_proc_text = @v_proc_text + 'FROM    etl.dbo.etl_controller' + @CRLF
SET @v_proc_text = @v_proc_text + 'WHERE   destination_table = @v_source_name' + @CRLF

SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'BEGIN TRY' + @CRLF
SET @v_proc_text = @v_proc_text + 'BEGIN TRANSACTION' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'MERGE ' + @p_target_table_name + ' AS T' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + 'USING' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB +'( SELECT DISTINCT ' + @v_source_fields + ', CASE WHEN s1.CMTLVL IN ( ''I'', ''U'' ) THEN ''M'' ELSE ''D'' END AS CMTLVL  , s1.TMSTMP' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + @v_target_fields + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + @TAB + 'CHECKSUM(' + @v_target_fields + ') as etl_checksum' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + @TAB + 'FROM ' + @p_source_table_name + ' s1 INNER JOIN (SELECT ' + @v_primary_key_fields + ',MAX(TMSTMP) as TMSTMP FROM ' +@p_source_table_name+' group by ' +@v_primary_key_fields +' ) as s2 on ' + @v_stg_join_fields + ' AND s1.tmstmp = s2.TMSTMP ) AS S ' + @CRLF
SET @v_proc_text = @v_proc_text + 'ON (' + @v_join_fields + ')' + @CRLF
SET @v_proc_text = @v_proc_text + 'WHEN MATCHED' + @CRLF
SET @v_proc_text = @v_proc_text + 'THEN UPDATE' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + 'SET ' + @CRLF
SET @v_proc_text = @v_proc_text + @v_update_fields  + ', T.modified_datetime = S.TMSTMP,'+ @CRLF
SET @v_proc_text = @v_proc_text + 'T.deleted_from_source = CASE WHEN s.cmtlvl = ''D'' THEN 1 ELSE T.deleted_from_source END'+ @CRLF
SET @v_proc_text = @v_proc_text + 'WHEN NOT MATCHED BY TARGET ' + @CRLF
SET @v_proc_text = @v_proc_text + 'THEN ' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + 'INSERT ' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + @TAB + '(' + @v_shared_fields +  ', TMSTMP)'  + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + 'VALUES' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB + @TAB + '(' + @v_shared_fields + ', S.TMSTMP) ;' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + 'OUTPUT $action , Inserted.* , Deleted.* ;' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + '/*Collect values for the etl_contoller:*/' + @CRLF	 
SET @v_proc_text = @v_proc_text + 'SET @v_rows_processed = ROWCOUNT_BIG()' + @CRLF	 
SET @v_proc_text = @v_proc_text + 'SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )' + @CRLF	          
SET @v_proc_text = @v_proc_text + @CRLF			 
SET @v_proc_text = @v_proc_text + 'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + 'SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +      '@v_max_event_id)' + @CRLF	     
SET @v_proc_text = @v_proc_text + @CRLF        
--SET @v_proc_text = @v_proc_text + 'SELECT  @v_data_datetime = max(insert_datetime)' + @CRLF	 
--SET @v_proc_text = @v_proc_text + @TAB +      'FROM  ' + @p_target_table_name + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF        
SET @v_proc_text = @v_proc_text + '/*Update etl_controller:*/' + @CRLF
SET @v_proc_text = @v_proc_text + 'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +     '@pn_rows_processed = @v_rows_processed,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pdt_data_datetime = @v_data_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +            '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +            '@pn_error_number = @v_error, @ps_comment = NULL,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +            '@pn_max_processed_event_id = @v_max_event_id	' + @CRLF	 												
SET @v_proc_text = @v_proc_text + @CRLF						
SET @v_proc_text = @v_proc_text + @TAB +        'COMMIT TRANSACTION' + @CRLF	 		
SET @v_proc_text = @v_proc_text + 'END TRY' + @CRLF	 
SET @v_proc_text = @v_proc_text + 'BEGIN CATCH' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +       'IF @@TRANCOUNT > 0' + @CRLF	  
SET @v_proc_text = @v_proc_text + @TAB +           'ROLLBACK TRANSACTION ;' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + '/*Update etl_controller:*/' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +       'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +       'SET @v_error = ERROR_NUMBER()' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +       'SET @v_error_severity = ERROR_SEVERITY() ;' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +       'SET @v_error_state = ERROR_STATE() ;' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF	
SET @v_proc_text = @v_proc_text + 'SET @v_user_message = ''Error: Loading ''  + @v_process_name' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +          '+ '' data between event range ''' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '+ ISNULL(CAST(@v_data_datetime AS VARCHAR), ''NULL'') + '' and ''' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), ''NULL'') + '' .''' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF		
SET @v_proc_text = @v_proc_text + 'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pn_rows_processed = @v_rows_processed,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pdt_data_datetime = @v_data_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pn_error_number = @v_error, @ps_comment = @v_user_message,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +           '@pn_max_processed_event_id = @v_max_event_id' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + '/*Log error in error_log table */' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +      'EXEC etl.dbo.insert_error_log @process_name = @v_process_name,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +@TAB +          '@user_message = @v_user_message, @status = 0,' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +@TAB +          '@remedy = ''Contact DB-DW''' + @CRLF	 	
SET @v_proc_text = @v_proc_text + @CRLF
SET @v_proc_text = @v_proc_text + '/*Raise error to SQL Agent*/' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +      'SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;' + @CRLF	 
SET @v_proc_text = @v_proc_text + @TAB +      'RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )' + @CRLF	 
SET @v_proc_text = @v_proc_text + @CRLF		
SET @v_proc_text = @v_proc_text + 'END CATCH' + @CRLF	 

IF @p_execute = 1 
BEGIN
    EXEC (@v_proc_text) 
    EXEC etl.dbo.load_etl_controller_default @ps_source_name =  @p_source_system,
    @ps_process_name = @v_sproc_name, 
    @ps_source_table = @p_source_table_name, 
    @ps_destination_table = @p_target_table_name,
    @ps_process_type = 'LOAD'    
END  
ELSE 
	PRINT @v_proc_text
