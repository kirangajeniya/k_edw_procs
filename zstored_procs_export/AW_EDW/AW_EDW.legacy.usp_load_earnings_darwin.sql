-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_earnings_darwin


CREATE PROCEDURE legacy.usp_load_earnings_darwin
AS 

/*
 *	Name:			legacy.load_earnings_darwin
 *	Author:			
 *	Date:			2011-06-08
 *	Description:	
 *	Revision:		2012-03-07 T.Pickrell - Update for dragon earnings being calculated in EDW
 *	         		2012-05-31 R.McDowell - added stats / index
 *	         		2012-08-08 T.Pickrell - Update for gross & ceded gross premium tables being combined into one table
 *	         		2012-08-29 T.Pickrell - added dynamic stat create for legacy.darwin_earnings table
 *	         		2012-09-12 T.Pickrell - Take out call to etl.audit.log_isql_etl_end proc, no longer needed
 *	         		2012-10-18 T.Pickrell - add transaction lob code to earnings table
 *	         		2012-12-04	rmm		-	added dynamic stats call to darwin_premiums and darwin_policy_details and darwin_gross_premiums
 *	         		2012-12-06	tap		-	add include list for indexes on darwin_premiums and darwin_policy_details
 *	         		2012-12-07	rmm		--	removed dynamic stats call & added specifc column stats
 *	         		2012-12-13	tap		-	Performance tune
 *	         		2013-01-30	tap		-	Performance tune
 *	         		2013-02-05	tap		-	Performance tune
 *	         		2013-02-07	tap		-	Change proc to build darwin earnings in a new table and then replace old table when earnings is built
 *	         		2014-04-18	tap		-	Update darwin_policy_details table index
 *	         		2014-07-29	tap		-	Add YOA to darwin_policy_details index
 *	         		2016-11-10 T.Pickrell - Only load earnings table for acct periods > last earnings acct period loaded, update policy data from policies changed in the dragon delta view
 *	         		2017-06-27 RMG    - Move 'Allow_Dashboard_Refresh' flag update to proc Dashboard.dbo.usp_load_dashboard_staging_area
 *                                  AccuRev 3670. SD-4875, CCB #8821.
 *
 */

    SET NOCOUNT ON
	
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
					
        EXEC AW_EDW.legacy.usp_stage_darwin_earnings_tables
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Dragon_Gross
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Dragon_Ceded
				
        EXEC AW_EDW.legacy.usp_load_darwin_gross_premiums
		
        EXEC AW_EDW.legacy.usp_load_darwin_premiums
				
        EXEC AW_EDW.legacy.usp_clean_darwin_premiums
						
        EXEC AW_EDW.legacy.usp_load_darwin_policy_details
						
        EXEC AW_EDW.legacy.usp_load_darwin_earnings

        EXEC AW_EDW.legacy.usp_clean_darwin_earnings
						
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

