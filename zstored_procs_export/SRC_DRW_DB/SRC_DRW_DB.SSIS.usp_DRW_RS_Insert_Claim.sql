-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RS_Insert_Claim


CREATE PROCEDURE SSIS.usp_DRW_RS_Insert_Claim
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RS_Insert_Claim 
	
	
		*	07/24/2009 rmotiani
		*	5/21/12 -	RMM		added update stats code on [EDW_PREPROD].[WHSUSR].[RS_Direct_Underwriting]
			5/22/12	-	TQ		added participant
			5/22/12 -	rmm		added stats
			6/05/12 -	GE		change Defense paid to include Defense subro/salvage 
			1/2/13		rmm		template
			1/30/13		tap		performance tune
  **		09/02/2015  Robert Mc Gonigle  Updated call of usp_load_rs_direct_claim_darwin and
  **                                   usp_update_rs_direct_claim_darwin.
  **                                   These procs have been moved to edw_preprod.
  **                                   AccuRev #1658. INC0229633, CCB #5552.			
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

	/*****DISABLE Dragon for EDW *********/
			EXEC dbo.usp_clean_RS_claim_darwin
			EXEC EDW_PREPROD.dbo.usp_load_rs_direct_claim_darwin
			EXEC EDW_PREPROD.dbo.usp_update_rs_direct_claim_darwin
			EXEC EDW_PREPROD.dbo.usp_update_rs_direct_underwriting_genius
			--EXEC EDW_PREPROD.dbo.usp_stage_rs_direct_underwriting_darwin
			EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_darwin
						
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

