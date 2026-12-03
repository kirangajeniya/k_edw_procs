-- Database: ETL
-- Schema: dbo
-- Procedure: load_insight_etl_group


CREATE PROCEDURE [dbo].[load_insight_etl_group]
    @ps_group_name VARCHAR(100),
	@ps_parameter VARCHAR(100) 
AS 

/*
 *	Name:		load_etl_group
 *	Author:		Neil Reilly
 *	Date:		2013-06-10
 */ 
 
    BEGIN
        SET NOCOUNT ON

        DECLARE load_sproc_name CURSOR
        FOR
            SELECT  process_name ,
                    destination_database ,
                    source_database ,
                    parameter ,
                    is_parameterized
            FROM    dbo.etl_controller
            WHERE   1 = 1
                    AND is_active = 1
                    AND group_name = @ps_group_name
					AND parameter = @ps_parameter
            ORDER BY process_sequence_number
		DECLARE @vs_is_parameterized BIT
		DECLARE @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT 


        DECLARE @vs_execstr NVARCHAR(200)

        DECLARE @vs_process_name VARCHAR(100)
        DECLARE @vs_destination_database VARCHAR(100)
        DECLARE @vs_source_database VARCHAR(100)
        DECLARE @vs_parameter VARCHAR(100)

        OPEN load_sproc_name
        FETCH load_sproc_name INTO @vs_process_name, @vs_destination_database,
            @vs_source_database, @vs_parameter, @vs_is_parameterized
        IF ( @@FETCH_STATUS <> 0 ) -- No active processes
            BEGIN
                CLOSE load_sproc_name
                DEALLOCATE load_sproc_name
                PRINT 'No active processes'
                RETURN -1
            END
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN
                IF ( @vs_is_parameterized = 1 ) 
                    BEGIN
                        SET @vs_execstr = @vs_destination_database + '.'
                            + @vs_process_name + ' ' + ISNULL(@vs_parameter,
                                                              '')
                    END                
                ELSE 
                    BEGIN
                        SET @vs_execstr = @vs_destination_database + '.'
                            + @vs_process_name
                    END
                
                PRINT @vs_execstr

                BEGIN TRY 

					EXEC sp_executesql @vs_execstr
                		
				END TRY
				
				BEGIN CATCH 
				
                        --IF @@TRANCOUNT > 0 
                        --    BEGIN
                        --        ROLLBACK TRANSACTION;
                        --    END
                        
						/*Log error in error_log table */

						EXEC etl.dbo.insert_error_log @process_name = 'load_insight_etl_group',
							@object_name = @ps_group_name, @user_message = 'error loading ',
							@status = 0, @remedy = 'Contact EDW team'

						/*Raise error to SQL Agent*/

						SET @v_user_message = ERROR_MESSAGE();
						SET @v_error_severity = ERROR_SEVERITY();
						SET @v_error_state = ERROR_STATE();

						RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

						CLOSE load_sproc_name
						DEALLOCATE load_sproc_name

				END CATCH	
								
				FETCH load_sproc_name INTO @vs_process_name,
                    @vs_destination_database, @vs_source_database,
                    @vs_parameter, @vs_is_parameterized
            END
            
        CLOSE load_sproc_name
        DEALLOCATE load_sproc_name
        
        EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = NULL,
            @ps_group_name = @ps_group_name, @ps_batch_group_name = NULL, @ps_parameter = @ps_parameter

        RETURN 0
    END
