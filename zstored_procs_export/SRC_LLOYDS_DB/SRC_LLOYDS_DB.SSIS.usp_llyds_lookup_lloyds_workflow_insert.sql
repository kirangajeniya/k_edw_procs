-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_workflow_insert


CREATE PROCEDURE SSIS.usp_llyds_lookup_lloyds_workflow_insert
AS 


/**********************************************************************************
**     Name:    usp_llyds_lookup_lloyds_workflow_insert
**     Desc:    Loads tbl_lookup_lloyds_workflow from staging
**     Tables:  
**		   EDW_PREPROD.dbo.tbl_lookup_lloyds_workflow
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/30/2011	Rohit Motiani   Initial Version
**		09/09/2011	Rohit Motiani   Initial Version
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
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

			/* Start logic */

				TRUNCATE TABLE EDW_PREPROD.dbo.tbl_lookup_lloyds_workflow
				
				INSERT INTO EDW_PREPROD.dbo.tbl_lookup_lloyds_workflow
				 (
				   policy_number
				   ,policy_name
				   ,period_from
				   ,period_to
				   ,lloyds_class_name
				   ,policy_status
				   ,underwriting_year
				   ,exposure_territory
				   ,declinature_reason
				   ,quote_ntu_reason
				   ,is_submission
				   ,entered_date
				 )
           
				 SELECT 

							policy_number
						   ,policy_name
						   ,period_from
						   ,period_to
						   ,lloyds_class_name
						   ,policy_status
						   ,underwriting_year
						   ,exposure_territory
						   ,declinature_reason
						   ,quote_ntu_reason
						   ,is_submission
						   ,entered_date
				           
				 FROM EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow--load from staging
			
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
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

        SET @v_user_message = 'Error: Loading data in tbl_lookup_lloyds_workflow '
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

