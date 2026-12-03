-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_stage_darwin_earnings_tables


CREATE PROCEDURE legacy.usp_stage_darwin_earnings_tables
AS 

/*
 *	Name:			legacy.usp_stage_darwin_earnings_tables
 *	Author:			
 *	Date:			2011-06-07
 *	Description:	
 *	Revision:		2012-03-07 T.Pickrell - Update for dragon earnings being calculated in EDW
 *	         		6/21/12		rmm		adding index drops for ibnr
 *	         		7/13/12		rmm		added indexes / stats for drw gross prem
 *	         		7/27/12		tap		fix drop on index idx_ibnr_quarterly_allocations2, index name was incorrectly spelled
 *	         		8/29/12		tap		change proc to drop tables instead or truncate tables and drop indexes
 *	         		2/5/13		tap		change proc to not drop tables darwin_gross_premiums & darwin_premiums
 *	         		2/7/13		tap		Change proc to build darwin earnings in a new table and then replace old table when earnings is built
 *	         		11/10/16	tap		Remove drop of darwin_policy_details table
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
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
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        IF EXISTS ( SELECT  *
                    FROM    AW_EDW.dbo.sysobjects
                    WHERE   name = 'darwin_earnings_previous_day' ) 
            DROP TABLE AW_EDW.legacy.darwin_earnings_previous_day

        IF EXISTS ( SELECT  *
                    FROM    AW_EDW.dbo.sysobjects
                    WHERE   name = 'darwin_earnings_current_day' ) 
            DROP TABLE AW_EDW.legacy.darwin_earnings_current_day

			/*Gather info for etl_controller*/
                       
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
		SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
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
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

