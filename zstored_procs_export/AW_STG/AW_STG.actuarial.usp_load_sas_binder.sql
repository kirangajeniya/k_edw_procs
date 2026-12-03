-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_binder


--exec actuarial.usp_load_sas_binder
--SELECT * FROM actuarial.sas_binder

CREATE PROCEDURE actuarial.usp_load_sas_binder
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_sas_binder
	*		Desc:	Loads underlying layer tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.sas_binder
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
	**	05/14/2015	Robert Mc Gonigle  Initial version.
	**                                 Added as part of:
	**                                 AccuRev 1420, INC0206826, CCB #5116.
	******************************************************************************/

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
		
			-- Truncate table
			TRUNCATE TABLE actuarial.sas_binder
 
			-- Load table
			INSERT INTO [AW_STG].[actuarial].[sas_binder]
           ([policynumber]
	        , [policytype]
	        , [masterpolicy]
	        , [yoa]
	        , [bordereaufrequency]
	        , [masterepi]
	        , [Source]) 
			SELECT DISTINCT
            [policynumber]
	        , [policytype]
	        , [masterpolicy]
	        , [yoa]
	        , [bordereaufrequency]
	        , [masterepi]
	        , [Source]
	    FROM EDW_PREPROD.dbo.LOOKUP_BINDER
 					
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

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

        SET @v_user_message = 'Error: Loading fact table actuarial.SAS_Binder for SAS Reporting'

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
            @status = 0, @remedy = 'Contact EDW team.'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	



