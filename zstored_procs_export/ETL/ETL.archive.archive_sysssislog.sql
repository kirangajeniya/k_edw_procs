-- Database: ETL
-- Schema: archive
-- Procedure: archive_sysssislog


CREATE PROCEDURE [archive].[archive_sysssislog]
AS /*
 *	Name:			archive.archive_sysssislog
 *	Author:			Neil Reilly
 *	Date:			2011-05-22
 *	Description:	Archives sysssislog table to archive database
 *	Revision:		
 *
 */

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT 
        
    SET @v_error = 0
    SET @v_process_name = 'archive.archive_sysssislog'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_last_processed_event_id = dbo.get_last_processed_event_id(@v_process_name)

    SELECT  @v_max_event_id = MAX(id)
    FROM    dbo.sysssislog
    WHERE   starttime > GETDATE() - 1
            AND DATEPART(HOUR, starttime) <= 20

    IF ( @v_last_processed_event_id < @v_max_event_id ) 
        BEGIN

            BEGIN TRY 

                BEGIN TRANSACTION 
                
                INSERT  INTO archive.etl.sysssislog
                        ( event ,
                          computer ,
                          operator ,
                          source ,
                          sourceid ,
                          executionid ,
                          starttime ,
                          endtime ,
                          datacode ,
                          databytes ,
                          message
                        )
                        SELECT  event ,
                                computer ,
                                operator ,
                                source ,
                                sourceid ,
                                executionid ,
                                starttime ,
                                endtime ,
                                datacode ,
                                databytes ,
                                message
                        FROM    dbo.sysssislog
                        WHERE   id <= @v_max_event_id

                DELETE  FROM dbo.sysssislog
                WHERE   id <= @v_max_event_id

			/*Gather info for etl_controller*/
			
                SET @v_rows_processed = ROWCOUNT_BIG()
                SET @v_last_processed_event_id = @v_max_event_id

            
                -- get a list of the non-clustered indexes on the sysssislog table --
				DECLARE @vs_sql AS NVARCHAR(2000) ,
					@vs_iname AS VARCHAR(256)
				DECLARE cIdx CURSOR local
				FOR
					
					SELECT  i.name
					FROM    sys.tables t ( NOLOCK )
							INNER JOIN sys.schemas s ( NOLOCK ) ON s.schema_id = t.schema_id
																   AND s.name = 'dbo'
							INNER JOIN sys.indexes i ( NOLOCK ) ON i.object_id = t.object_id
																   AND i.type_desc <> 'CLUSTERED'
					WHERE   t.name = 'sysssislog'

				-- rebuild the indexes on the sysssislog table --
				OPEN cIdx ;
				FETCH NEXT FROM cIdx INTO @vs_iname ;
				WHILE @@fetch_status = 0 
					BEGIN
						SET @vs_sql = 'ALTER INDEX ' + @vs_iname + ' ON dbo.sysssislog REBUILD' ;
						EXEC sp_executesql @vs_sql ;
						FETCH NEXT FROM cIdx INTO @vs_iname ;
					END ;
				CLOSE cIdx ;
				DEALLOCATE cIdx ;

                SET @v_process_end_datetime = CURRENT_TIMESTAMP
            
            /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_max_external_event_id = 0,
                    @pn_rows_processed = @v_rows_processed,
                    @pn_error_number = 0, @ps_comment = NULL,
                    @pn_max_processed_event_id = @v_max_event_id

                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION ;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_max_external_event_id = 0,
                    @pn_rows_processed = @v_rows_processed,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_last_processed_event_id


			/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_process_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE() ;
                SET @v_error_severity = ERROR_SEVERITY() ;
                SET @v_error_state = ERROR_STATE() ;

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )



            END CATCH	
        END
