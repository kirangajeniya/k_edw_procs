-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_earnings_genius_openbox


CREATE PROCEDURE legacy.usp_load_earnings_genius_openbox
AS 

/*
 *	Name:			legacy.load_earnings_genius_openbox
 *	Author:			Neil Reilly
 *	Date:			2011-05-07
 *	Description:	
 *	Revision:		7/13/12 tap Update to fix policies not being 100% fully earned when expired
 *	         		8/29/12	tap Update proc for transactional lob and product dept codes in table tbl_ep_gp
 *	         		9/12/12	tap Update proc for seperate genius gross and ceded earnings routines
 *	         		11/20/12 rmm modify load_policy_details index
 *	         		12/5/12 tap add stats to genius_premiums and genius_policy_details tables
 *	         		12/17/12 tap add stats for TXN_PROD_DEPT_NM in rs_direct_underwriting
 *	         		01/30/13 tap performance tune
 *	         		2/1/13	 rmm modified idx to ONLINE = ON
 *	         		2/5/13	 tap move rebuild of idx_load_earnings on RS_DIRECT_UNDERWRITING to post build update proc
 *	         		2/7/13	 tap Change proc to build genius earnings in a new table and then replace old table when earnings is built
 *	         		3/3/13	 tap Add solvency_II_regulatory_key
 *	         		12/12/13 tap Update proc for seperate openbox gross and ceded earnings routines
 *	         		4/18/14  tap Add statistics to genius_gross_premiums,genius_earned_premiums & genius_premiums
 *	         		3/12/15  tap modify idx_load_earnings on AW_STG.dbo.mpd_ep_gp table
 *	         		5/7/15   tap remove index and stat creation on genius_gross_premiums table - not dropped and recreated any longer
 *	         		11/4/16  tap Only load premiums for acct periods > last earnings acct period loaded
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
  		
        EXEC legacy.usp_stage_genius_earnings_tables
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Genius_Gross
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Genius_Ceded
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Openbox_Gross
				
        EXEC AW_EDW.legacy.usp_STG_EarnedPremium_Openbox_Ceded
				
        EXEC legacy.usp_load_genius_gross_premiums
		
        EXEC legacy.usp_load_genius_premiums
				
        EXEC legacy.usp_clean_genius_premiums
						
        EXEC legacy.usp_load_genius_policy_details
						
        EXEC legacy.usp_load_genius_earnings

        EXEC legacy.usp_clean_genius_earnings

        ------------------------------------------------------------------------------------------------------
				
        EXEC msdb..sp_start_job @job_name = 'database_maintenance.earnings_indexes', @step_name = 'Genius done', @output_flag = 0 
												
        ------------------------------------------------------------------------------------------------------
				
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

