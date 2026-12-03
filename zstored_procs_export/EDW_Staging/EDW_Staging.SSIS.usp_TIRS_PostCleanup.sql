-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_TIRS_PostCleanup


CREATE PROCEDURE [SSIS].[usp_TIRS_PostCleanup]
AS 

	/*****************************************************************************
  
		* Purpose:	Updates EDW_Staging table
			
		 02/06/2009 rmotiani	version 1
		12/27/12	rmm			proc template
		3/14/13		rmm			added logic to make [STATE] only 2 chars
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		




				update EDW_Staging.dbo.TIRS_STG_CLM_TDS_Claim
				set PLCY_PRD_FRM = '1986M09D08'
				Where CLM_TXN_CD in ('8773','1187')

				update EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting
				set DUE_DT = '2020M06D15'
				where DUE_DT = '2050M06D15'


				update EDW_Staging.dbo.TIRS_CSH_STG_TDS_CASH 
				set PRD_BOOK_ITEM = '2020M03D01'
				where PRD_BOOK_ITEM = '2050M03D01'


				update EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting
				set due_dt = '2004M07D01'
				where due_dt = '0120M07D01'

				-- TQ added 30-Jun-2007
				-- 
				update EDW_Staging.dbo.TIRS_STG_CBE_BrokerCompany
				set brkr_parent_key = 20838
				where brkr_parent_key = 2762


				update EDW_Staging.dbo.TIRS_STG_ACCT_TDS_Accounting
				set due_dt = '2009M09D01',
				accnt_to_dt = '2009M09D01'
				where doc_nbr in ('95482', '95930', '95931')



				UPDATE SRC_TIRS_DB.dbo.claim_trans set cedent_as_at_dt = '2013-01-01' 
				where cedent_as_at_dt='1201-01-01'


				UPDATE SRC_TIRS_DB.dbo.vw_producer set [state] = case when len([state])>2 then 'NA' else [state] end



						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


