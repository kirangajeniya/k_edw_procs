-- Database: AW_STG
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
          
--SET @p_source_table_name = 'EKSEDF00'          
--SET @p_target_table_name = 'GENIUS.ZKSEDF00'          
--SET @p_source_system = 'genius'           
          
DECLARE @v_proc_text VARCHAR(MAX) ,          
    @v_join_fields VARCHAR(8000) ,          
    @v_sproc_name VARCHAR(128) ,          
    @v_source_fields VARCHAR(8000) ,          
    @v_target_fields VARCHAR(8000) ,          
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
	@v_PK_column AS VARCHAR(250),           
    @CRLF CHAR(2) ,          
    @TAB CHAR(1),          
    @v_source_name VARCHAR(128),          
    @v_table_name VARCHAR(128), 
    @v_touch CHAR(1),                   
    @v_qry_text varchar(8000) 
          
SET @TAB = CHAR(9)          
SET @CRLF = CHAR(13) + CHAR(10)          
          
SET @v_proc_text = ''          
SET @v_join_fields = ''          
SET @v_shared_fields = ''          
SET @v_source_fields = ''          
SET @v_target_fields = ''          
SET @v_update_fields = ''          
SET @v_sproc_name = 'stage_' + RIGHT(@p_target_table_name,LEN(@p_target_table_name)-7)          
             
SET @v_proc_text = @v_proc_text          
    + 'IF EXISTS(SELECT * FROM sysobjects WHERE name = ''' + @v_sproc_name + ''')' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + 'DROP PROC ' + @p_source_system + '.' + @v_sproc_name + @CRLF          
IF @p_execute = 0           
    SET @v_proc_text = @v_proc_text + 'GO' + @CRLF          
          
SET @v_proc_text = @v_proc_text + @CRLF          
          
IF @p_execute = 1           
BEGIN          
    EXEC (@v_proc_text)          
	SET @v_proc_text = ''           
END              

DECLARE cursor_key_fields CURSOR FOR          
SELECT *          
FROM etl.dbo.get_table_column_info(RIGHT(@p_target_table_name,LEN(@p_target_table_name)-7)   )          
ORDER BY 2          
          
OPEN cursor_key_fields          
          
FETCH  NEXT           
FROM  cursor_key_fields           
INTO  @v_source_name,@v_table_name, @v_column_name, @v_column_ID, @v_is_primary_key, @v_alternate_type,           
   @v_column_length, @v_column_precision, @v_column_scale, @v_is_nullable,           
   @v_is_identity, @v_type_name, @v_default_value          
               
WHILE ( @@FETCH_STATUS = 0 )           
    BEGIN          
        IF ( @v_is_identity = 0 )           
            BEGIN                            
          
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
           
 -- update fields            
                              
                IF ( @v_column_name NOT IN ( 'insert_datetime',          
                                           'modified_datetime', 'deleted_from_source' ) )           
                    BEGIN          
                        IF ( @v_update_fields <> '' )           
                 BEGIN          
                                SET @v_update_fields = @v_update_fields + ', ' + @CRLF           
                            END              
                        SET @v_update_fields = @v_update_fields + @TAB + @TAB + @TAB + 'T.'          
                                + @v_column_name + ' = ' + 'S.' + @v_column_name          
                                + ' '           
                                                                 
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
           
 -- target fields          
           
                IF ( @v_column_name NOT IN ( 'insert_datetime',          
                                           'modified_datetime', 'deleted_from_source' , 'etl_checksum') )           
                    BEGIN                                     
                        IF ( @v_target_fields <> '' )           
                            BEGIN          
                                SET @v_target_fields = @v_target_fields + ', '          
                            END          
                        SET @v_target_fields = @v_target_fields + @v_column_name + ' '          
                                  
                        IF (@v_column_id % 10 = 0)           
                            SET @v_target_fields = @v_target_fields + @CRLF           
                                                                  
                    END                        
                              
   -- source fields                            
                              
                IF ( @v_column_name NOT IN ( 'insert_datetime',          
                                           'modified_datetime', 'deleted_from_source', 'etl_checksum'  ) )           
                    BEGIN                                     
                        IF ( @v_source_fields <> '' )           
                            BEGIN          
                                SET @v_source_fields = @v_source_fields + ', '          
                            END          
                        SET @v_source_fields = @v_source_fields + 'S.' + @v_column_name + ' '            
                                  
                        IF (@v_column_id % 10 = 0)           
                            SET @v_source_fields = @v_source_fields + @CRLF           
                                    
                    END                   
          
            END                             
          
        FETCH  NEXT           
 FROM  cursor_key_fields           
 INTO  @v_source_name,@v_table_name, @v_column_name, @v_column_ID, @v_is_primary_key, @v_alternate_type,           
   @v_column_length, @v_column_precision, @v_column_scale, @v_is_nullable,           
   @v_is_identity, @v_type_name, @v_default_value          
    END          
          
CLOSE cursor_key_fields          
DEALLOCATE cursor_key_fields          

SET @v_qry_text = ''          
                 
SET @v_qry_text = @v_qry_text+ @TAB + '''INSERT INTO ' + @p_target_table_name + @CRLF          
SET @v_qry_text= @v_qry_text + @TAB + @TAB +'(' + @CRLF          
SET @v_qry_text = @v_qry_text+ @TAB + @TAB + @TAB + @v_shared_fields + ',CMTLVL, TMSTMP'+ ')' + @CRLF          
SET @v_qry_text= @v_qry_text+ @TAB + @TAB + @TAB + 'SELECT ' + @v_shared_fields + ',CMTLVL, TMSTMP'+ '''' + @TAB 

SET @p_target_table_name = 'AW_STG.' + @p_target_table_name
          
-- sets the datetime the modification is made to the record in the target table          
SET @v_join_fields = RTRIM(@v_join_fields)          
IF RIGHT(@v_join_fields, 3) = 'AND'           
SET @v_join_fields = LEFT(@v_join_fields,(LEN(@v_join_fields) - 3))          
          
SET @v_proc_text = ''           
SET @v_proc_text = @v_proc_text + 'CREATE PROC ' + @p_source_system + '.' + @v_sproc_name + @CRLF          
SET @v_proc_text = @v_proc_text + @CRLF          
    + '----------------------------------------------------------------------------'          
    + @CRLF          
SET @v_proc_text = @v_proc_text + '-- Author: '+ @TAB + @TAB + @TAB +'N Reilly' + @CRLF          
SET @v_proc_text = @v_proc_text + '-- Date: ' + @TAB + @TAB + CAST(GETDATE() AS CHAR(12))          
    + @CRLF          
SET @v_proc_text = @v_proc_text           
    + '-- Description: ' + @TAB + 'Loads records into '          
    + @p_target_table_name + @CRLF          
SET @v_proc_text = @v_proc_text + '-- Revision: ' + @CRLF          
SET @v_proc_text = @v_proc_text          
    + '----------------------------------------------------------------------------'''          
    + @CRLF + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + 'AS' + @CRLF          
          
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET NOCOUNT ON' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET XACT_ABORT ON' + @CRLF          
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_source_name VARCHAR(75) , -- source of data' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_last_processed_audit_key BIGINT ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_max_audit_key BIGINT ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_max_external_event_id BIGINT,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_checkpoint BIGINT ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_process_start_datetime DATETIME , -- run start time' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_process_end_datetime DATETIME , -- run end time' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_rows_processed BIGINT , -- rows inserted' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_data_datetime DATETIME , -- data processed up to' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_user_message VARCHAR(8000) ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_error INT ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_error_severity INT ,' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_error_state INT, ' + @CRLF  
SET @v_proc_text = @v_proc_text + @TAB +        '@qry varchar(MAX), ' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_from VARCHAR(21), ' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +        '@v_to VARCHAR(21) ' + @CRLF  
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +   'SET @v_error = 0' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET @v_process_name = ''' + @v_sproc_name + '''' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET @v_source_name = ''' + @p_source_table_name + '''' + @CRLF          
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET @v_rows_processed = 0'  + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'SET @v_process_start_datetime = CURRENT_TIMESTAMP' + @CRLF          
SET @v_proc_text = @v_proc_text + @CRLF     
     
SET @v_proc_text = @v_proc_text + @TAB +    'SELECT  @v_data_datetime = data_datetime,' + @CRLF          
--SET @v_proc_text = @v_proc_text + @TAB +    '   @v_from = data_datetime,' + @CRLF          

--SET @v_proc_text = @v_proc_text + @TAB +    'SET ' + @CRLF      
SET @v_proc_text = @v_proc_text + @TAB +    '   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),' + @CRLF
SET @v_proc_text = @v_proc_text + @TAB +    '   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'FROM    etl.dbo.etl_controller' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB +    'WHERE   process_name = @v_process_name' + @CRLF          
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + 'BEGIN TRY' + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + 'BEGIN TRANSACTION' + @CRLF
SET @v_proc_text = @v_proc_text + @CRLF

SET @v_proc_text = @v_proc_text + 'SET @qry = ''''' + @CRLF         

--SET @v_proc_text = @v_proc_text + 'SET @qry = ''select * from ' + @v_table_name + ' where ' + @v_where + ' >= TO_DATE('''''''''' + @v_from + '''''''''', ''''''''%Y-%m-%d %H:%M:%S'''''''') and ' + @v_where + ' < TO_DATE('''''''''' + @v_to + '''''''''', ''''''''%Y-%m-%d %H:%M:%S'''''''')'''  + @CRLF           

SET @v_proc_text = @v_proc_text + 'SET @qry = ''select * from EDWLIB.' + @p_source_table_name + ' where tmstmp >= '''''''''' + @v_from + '''''''''' and tmstmp < '''''''''' + @v_to + '''''''''''''  + @CRLF  
--SET @v_proc_text = @v_proc_text + 'SET @qry = ''select * from BDA400B.AWACQGPL.' + @v_table_name + ' where tmstmp >= '' + @v_from + '' and tmstmp < '' + @v_to + '')'''  + @CRLF           
SET @v_proc_text = @v_proc_text + 'SET @qry = '' from Openquery(GENIUS,'''''' + @qry + '''''')'''  + @CRLF          
SET @v_proc_text = @v_proc_text + 'SET @qry = ' + @v_qry_text + ' + @qry' + @CRLF          
SET @v_proc_text = @v_proc_text + 'EXEC (@qry)' + @CRLF    

--SET @v_proc_text = @v_proc_text + @TAB + 'INSERT INTO ' + @p_target_table_name + ' (' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @v_shared_fields + ',CMTLVL, TMSTMP'+ ')' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + 'SELECT' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + @v_shared_fields + ',CMTLVL, TMSTMP' + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + 'FROM GENIUS_TRIGGER_TEST.BDA400B.AWACQGPL.' + @p_source_table_name + @CRLF
--SET @v_proc_text = @v_proc_text + @TAB + @TAB + 'WHERE TMSTMP > @v_from and TMSTMP <= @v_to ' + @CRLF
--SET @v_proc_text = @v_proc_text + @CRLF + @CRLF
SET @v_proc_text = @v_proc_text + @TAB +  '/*Collect values for the etl_contoller:*/' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +        'SET @v_rows_processed = ROWCOUNT_BIG()' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +        'SET @v_last_processed_audit_key = SCOPE_IDENTITY()' + @CRLF                     
SET @v_proc_text = @v_proc_text + @TAB +        'SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)' + @CRLF                     
SET @v_proc_text = @v_proc_text + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  '/*Log the process to the etl_controller table:*/' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +        'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF           
SET @v_proc_text = @v_proc_text + @TAB +        'SELECT @v_data_datetime = MAX(tmstmp) FROM ' + @p_target_table_name + @CRLF           
SET @v_proc_text = @v_proc_text + @CRLF                  
SET @v_proc_text = @v_proc_text + @TAB +        'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +     '@pn_rows_processed = @v_rows_processed,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pn_max_external_event_id = @v_max_external_event_id,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pdt_data_datetime = @v_data_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +            '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +            '@pn_error_number = @v_error, @ps_comment = NULL,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +            '@pn_max_processed_event_id = @v_max_audit_key ' + @CRLF                        
SET @v_proc_text = @v_proc_text + @CRLF                
SET @v_proc_text = @v_proc_text + @TAB + @TAB +        'COMMIT TRANSACTION' + @CRLF              
SET @v_proc_text = @v_proc_text + @TAB +    'END TRY' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +    'BEGIN CATCH' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +       'IF @@TRANCOUNT > 0' + @CRLF             
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           'ROLLBACK TRANSACTION ;' + @CRLF            
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + '/*Log the process to the etl_controller table:*/' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +       'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +       'SET @v_error = ERROR_NUMBER()' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +       'SET @v_error_severity = ERROR_SEVERITY() ;' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +       'SET @v_error_state = ERROR_STATE() ;' + @CRLF            
SET @v_proc_text = @v_proc_text + @CRLF           
SET @v_proc_text = @v_proc_text + @TAB +        'SET @v_user_message = ''Error: Loading ''  + @v_process_name' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +          '+ '' data between event range ''' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '+ ISNULL(CAST(@v_from AS VARCHAR), ''NULL'') + '' and ''' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '+ ISNULL(CAST(@v_to AS VARCHAR), ''NULL'') + '' .''' + @CRLF            
SET @v_proc_text = @v_proc_text + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +        'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pn_rows_processed = @v_rows_processed,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pdt_data_datetime = @v_data_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pn_error_number = @v_error, @ps_comment = @v_user_message,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB + @TAB +           '@pn_max_processed_event_id = @v_max_audit_key' + @CRLF            
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + '/*Log the error into the error_log table */' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  @TAB +      'EXEC etl.dbo.insert_error_log @process_name = @v_process_name,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  @TAB +@TAB +          '@user_message = @v_user_message, @status = 0,' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  @TAB +@TAB +          '@remedy = ''Contact DB-DW''' + @CRLF             
SET @v_proc_text = @v_proc_text + @CRLF          
SET @v_proc_text = @v_proc_text + @TAB + '/*Still need to raise the Error back to SQL Agent*/' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  @TAB +      'SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;' + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +  @TAB +      'RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )' + @CRLF            
SET @v_proc_text = @v_proc_text + @CRLF            
SET @v_proc_text = @v_proc_text + @TAB +    'END CATCH' + @CRLF            
       
IF @p_execute = 1           
BEGIN          
    EXEC (@v_proc_text)           
    --EXEC etl.dbo.load_etl_controller_default @ps_source_name = @p_source_system,          
    --@ps_process_name = @v_sproc_name,           
    --@ps_source_table = @p_source_table_name,           
    --@ps_destination_table = @p_target_table_name,          
    --@ps_process_type = 'STAGE'          
END            
ELSE           
 PRINT @v_proc_text 

