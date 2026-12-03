-- Database: Dashboard
-- Schema: stage
-- Procedure: usp_load_section_details



CREATE PROCEDURE [stage].[usp_load_section_details]
AS /*****************************************************************************
            **   Name:  stage.usp_load_section_details
            **   Desc:     stages Dashboard section_details data
            **   Tables:   aw_edw.legacy.genius_section_details and darwin_section_details
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    2012-02-27	Neil Reilly			Stages section_details data for dashboard process
            **		11/14/12	rmm					tuning
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
    DECLARE @vdt_date_key int = (SELECT etl.dbo.get_day_key(GETDATE()))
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name ) 
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                        
        /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

        /*Raise error to SQL Agent*/
    
            SET @vn_error_severity = 1 ;
            SET @vn_error_state = 10 ;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

        END

    ELSE 
        BEGIN


IF NOT EXISTS (SELECT * FROM edw_preprod.sys.indexes where name = 'idx_load_section_details' and object_id=object_id('EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW'))
CREATE NONCLUSTERED INDEX [idx_load_section_details] ON [EDW_PREPROD].[dbo].[ATT_PLCY_SECT_DET_EDW]  ([BE_ID] ASC) INCLUDE (OCC_LIMIT ,OCC_EXCH_RT ,OCC_ATTACH) WITH (SORT_IN_TEMPDB = ON, MAXDOP = 8) ON [Indexes]


            BEGIN TRY 

                BEGIN TRANSACTION 
         
                DECLARE @vn_today AS INT 
			
                SELECT  @vn_today = day_key
                FROM    etl.dbo.day
                WHERE   today = 1
         
                DELETE  stage.section_details
                WHERE   insert_day_key = @vn_today
                        OR insert_day_key < @vn_today - 1 
			
                INSERT  INTO stage.section_details
                        ( BE_ID ,
                          OCC_LIMIT ,
                          OCC_EXCH_RT ,
                          OCC_ATTACH ,
                          insert_day_key
                        )
                        ( SELECT  DISTINCT  BE_ID ,
                                    OCC_LIMIT ,
                                    OCC_EXCH_RT ,
                                    OCC_ATTACH ,
                                    @vdt_date_key
                          FROM      edw_preprod..ATT_PLCY_SECT_DET_EDW
                        )
        					  
        					  






        					  
        					                                                                   
            /*Gather info for etl_controller*/
                                                
                SET @vn_rows_processed = ROWCOUNT_BIG()
                SET @vn_last_processed_event_id = SCOPE_IDENTITY()
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id)
			                             
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     etl.dbo.DAY
                                               WHERE    today = 1
                                             )    

			/*Update etl_controller:*/
			                       
                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @vn_max_event_id                                                                                     
                                                                                                
                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION ;
                    END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading stage.section_details between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE() ;
                SET @vn_error_severity = ERROR_SEVERITY() ;
                SET @vn_error_state = ERROR_STATE() ;

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END



