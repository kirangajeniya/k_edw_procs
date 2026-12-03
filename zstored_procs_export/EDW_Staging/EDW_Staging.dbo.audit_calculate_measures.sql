-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_calculate_measures


--exec edw_staging.[dbo].[audit_calculate_measures]
/*

SELECT AuditResult = ISNULL(etlData, 'Unknown') FROM dbo.[_ETLControl]
WHERE etlKey = 'Build_Status'
  
TRUNCATE TABLE edw_staging.dbo.audit_result

  SELECT am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
  , ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
  FROM dbo.audit_measure am
  LEFT JOIN dbo.audit_result ar
  ON am.measure_key = ar.measure_key
  AND ar.is_current = 1
  WHERE am.is_active = 1
  AND GetDate() BETWEEN start_datetime AND end_datetime
*/

CREATE PROCEDURE dbo.audit_calculate_measures-- WITH EXECUTE AS 'edw_resultcheck'
AS 

/*****************************************************************************
**		Name:	dbo.audit_calculate_measures
**		Desc:	Executes the audit measure procs for the daily audit report.
**    Called by dw.run_result_checker job.
**
**		Date:		    Author:			       Description:
**		----------	------------	     ---------------------------------------
**	  07/07/2015  Robert Mc Gonigle  Initial version.
**                                   AccuRev #1536. INC0217358, CCB #5282.
**	  07/22/2015  Robert Mc Gonigle  Put audit result in email subject.
**                                   AccuRev #1562. INC0220118, CCB #5349.
**	  07/29/2015  Robert Mc Gonigle  Added code so that AWAC Helpdesk is included
**                                   in the audience if the audit fails.
**                                   AccuRev #1589. INC0222474, CCB #5389.
**	  08/19/2015  Robert Mc Gonigle  AWAC Helpdesk is included
**                                   in the audience if the audit fails.
**                                   AccuRev 1620, INC0225882, CCB #5458.
**	  01/21/2016  Robert Mc Gonigle  OpsGenie is included
**                                   in the audience if the audit generates
**                                   a warning.
**                                   AccuRev 1884, INC0261042, CCB #6194.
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

  --get the id of the audit report
  DECLARE @etl_alerter_key INT = 0
  
  SELECT @etl_alerter_key = MAX(etl_alerter_key)
  FROM etl.support.etl_alerter
  WHERE job_name = 'daily_audit'
  
  --remove AWAC Helpdesk from the audience for this report if it exists (maybe from a previous failure)
  DELETE FROM etl.support.alert_audience
  WHERE contact_key IN (SELECT contact_key FROM etl.support.contact WHERE contact_email IN ('sox@alliedworld.support', 'edwalerts@alliedworld.opsgenie.net'))
  AND etl_alerter_key = @etl_alerter_key
  
  
  --Call each of the audit procs entered in etl_controller, once complete, this will give us the complete audit
  SET @vs_user_message = 'Error calling individual audit procs.'
  EXEC etl.dbo.load_etl_group 'Build Audit'

  --Call stored procedure which will determine if the audit passed or failed and update the _ETLControl table accordingly
  EXEC dbo.check_audit_pass

  -- Get the audit result from _ETLControl
  DECLARE @AuditResult VARCHAR(10) = 'Unknown'
  SELECT @AuditResult = ISNULL(etlData, 'Unknown') FROM dbo.[_ETLControl]
  WHERE etlKey = 'Build_Status'


  --If the audit result is a failure or warning, we want to add AWAC Helpdesk to the audience that gets the audit email
  IF (@AuditResult != 'Success')
  BEGIN
    INSERT INTO etl.support.alert_audience (etl_alerter_key, standard_audience, escalation_audience, contact_key
    ,	render_preference_key)
    SELECT @etl_alerter_key, 1, 1, contact_key
    , 1
    FROM etl.support.contact
    WHERE contact_email IN ('sox@alliedworld.support')
    --If the audit result is a warning, we want to add OpsGenie to the audience that gets the audit email
    IF (@AuditResult = 'Warning')
    BEGIN
      INSERT INTO etl.support.alert_audience (etl_alerter_key, standard_audience, escalation_audience, contact_key
      ,	render_preference_key)
      SELECT @etl_alerter_key, 1, 1, contact_key
      , 1
      FROM etl.support.contact
      WHERE contact_email IN ('edwalerts@alliedworld.opsgenie.net')
    END
  END

  --Mark SSRS audit report subscription for processing
  UPDATE etl.support.etl_alerter
  SET schedule_override = 1
  , custom_subject = ('Daily Audit - ' + @AuditResult)
  , last_alert_datetime = @vdt_process_start_datetime
  WHERE job_name = 'daily_audit'

  -- NR updating scoreboard
  SET @vs_user_message = 'Error updating scorecard.'
  UPDATE etl.audit.scoreboard SET build_audit_time = CAST(GETDATE() AS TIME) WHERE build_audit_time IS NULL 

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

