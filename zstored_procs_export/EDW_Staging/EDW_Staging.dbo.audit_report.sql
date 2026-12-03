-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_report


--exec edw_staging.[dbo].[audit_report]

CREATE PROCEDURE dbo.audit_report
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_report
	**		Desc:	Called by the SSRS report 'Daily Audit' which is called by
	**          spAuditReport which is called by dw.run_result_checker job.
  **
	**
	**		Date:		    Author:		    	   Description:
	**		----------	------------	     ---------------------------------------
  **	  07/07/2015  Robert Mc Gonigle  Initial development.
	**                                   AccuRev #1536. INC0217358, CCB #5282.
	******************************************************************************/

SET NOCOUNT ON
--SET ANSI_WARNINGS OFF 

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

  -- Add message to indicate ETL will be STOPPED if differences exceed threshold
  SET @vs_user_message = 'Error checking audit fail threshold.'
  DECLARE @FailETL int = 0
  DECLARE @Audit_Difference_Threshold VARCHAR(20)
  DECLARE @WarningMessage VARCHAR(200) = ''

  DECLARE @Status VARCHAR(20)
        , @AsAtDate VARCHAR(20)

	SELECT @Status = etlData FROM edw_staging.dbo._ETLControl WHERE etlKey = 'Build_Status'
	SELECT @AsAtDate = CONVERT(VARCHAR(20),CAST(etlData AS DATETIME),107) FROM edw_staging.dbo._ETLControl WHERE etlKey = 'Build_Date'
	SELECT @Audit_Difference_Threshold = etlData FROM edw_staging.dbo._ETLControl	WHERE etlKey = 'Audit_Difference_Threshold'
	
  IF (@Status = 'Success')
  BEGIN
    SET @WarningMessage = 'Audit Status for ' + @AsAtDate + ': ' + @Status + '!' 
  END

  IF (@Status = 'Failure')
  BEGIN
    SET @WarningMessage = 'Audit Status for ' + @AsAtDate +
     ': ' + @Status + '! Audit difference threshold of ' + @Audit_Difference_Threshold + ' reached. ETL WILL BE HALTED!'
  END
  
  IF (@Status = 'Warning')
  BEGIN
    SET @WarningMessage = 'Audit Status for ' + @AsAtDate +
     ': ' + @Status + '! There are significant audit differences but ETL will continue.'
  END

	  SELECT  
	    @WarningMessage AS WarningMessage, am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value,
	    ISNULL(ar.src_value, 0) AS src_value,
	    ISNULL(ar.known_variance, 0) AS known_variance,
	    ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
    FROM edw_staging.dbo.audit_measure am
    LEFT JOIN edw_staging.dbo.audit_result ar
    ON am.measure_key = ar.measure_key
    AND ar.is_current = 1
    WHERE am.is_active = 1
    AND GETDATE() BETWEEN am.start_datetime AND am.end_datetime
    ORDER BY am.measure_order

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

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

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

