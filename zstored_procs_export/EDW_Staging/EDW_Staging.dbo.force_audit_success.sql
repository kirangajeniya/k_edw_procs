-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: force_audit_success



CREATE PROCEDURE dbo.force_audit_success 
AS 

/*****************************************************************************
**		Name:	dbo.force_audit_success
**		Desc:	Force a success audit when calculating measures not required.
**    
**
**		Date:		    Author:			       Description:
**		----------	------------	     ---------------------------------------
**	  06/28/2015	CDA						Initial version.
**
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
    @vs_object_name VARCHAR(50),
	@CurrentDateTime DATETIME 

SET @vn_error = 0
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
SET @vn_rows_processed = 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
SET @CurrentDateTime = GETDATE()

BEGIN TRY 

  --get the id of the audit report
  DECLARE @etl_alerter_key INT = 0
  
  SELECT @etl_alerter_key = MAX(etl_alerter_key)
  FROM etl.support.etl_alerter
  WHERE job_name = 'daily_audit';
  
  --remove AWAC Helpdesk from the audience for this report if it exists (maybe from a previous failure)
  DELETE FROM etl.support.alert_audience
  WHERE contact_key IN (SELECT contact_key FROM etl.support.contact WHERE contact_email IN ('sox@alliedworld.support', 'edwalerts@alliedworld.opsgenie.net'))
  AND etl_alerter_key = @etl_alerter_key;
  
/*  Do Not Recalculate Measures
  --Call each of the audit procs entered in etl_controller, once complete, this will give us the complete audit
  SET @vs_user_message = 'Error calling individual audit procs.'
  EXEC etl.dbo.load_etl_group 'Build Audit'
*/
	--get measure keys that need variances
--declare @CurrentDateTime DATETIME = getdate();
	IF OBJECT_ID(N'tempdb..#NewVariance') IS NOT NULL
	
	DROP TABLE #NewVariance;

	SELECT   
	am.measure_key
	,ar.diff_between_edw_and_src 
	INTO #NewVariance
					   FROM     EDW_Staging.dbo.audit_result ar
								JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
					   WHERE    is_current = 1
								AND ABS(ar.diff_between_edw_and_src) > 1
								AND am.measure_name NOT LIKE '%EDW yesterday / EDW today';
	--deactivate old variances
	update EDW_Staging.dbo.audit_known_variance set is_active = 0 where is_active = 1 
	AND (end_datetime < getdate()
	OR measure_key IN (SELECT measure_key FROM #NewVariance)
	);

	--add new variances
	WITH    diffs
			  AS ( SELECT   am.measure_name AS name ,
							ar.edw_value ,
							ar.src_value ,
							ar.known_variance ,
							(ISNULL(ar.known_variance,0.00) + ar.diff_between_edw_and_src) AS value,
							ar.audit_datetime
				   FROM     EDW_Staging.dbo.audit_result ar
							JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
				   WHERE    is_current = 1
							AND ABS(ar.diff_between_edw_and_src) > 1
							AND am.measure_name NOT LIKE '%EDW yesterday / EDW today'
				 )

		INSERT  INTO EDW_Staging.dbo.audit_known_variance
				( measure_key ,
				  known_variance ,
				  start_datetime ,
				  end_datetime ,
				  entered_datetime ,
				  comments ,
				  is_active
				)
				SELECT  measure_key ,						
						case when measure_key in (7,12,121/*,9,10*/) then diffs.value*-1 else diffs.value end AS known_variance ,
						@CurrentDateTime AS start_datetime ,
						DATEADD(hh, 8, @CurrentDateTime) AS end_datetime ,
						@CurrentDateTime AS entered_datetime ,
						diffs.name + ' error. Will be corrected in next run.' AS comments ,
						1 AS is_active
				FROM    EDW_Staging.dbo.audit_measure -- join to this table to get the measure key
						CROSS JOIN diffs
				WHERE   measure_name = diffs.name
						AND @CurrentDateTime BETWEEN start_datetime
											 AND     end_datetime
						AND is_active = 1 
	order by measure_key;

	--update measure_results based of new variance, temp measure key

	update AR
	set AR.known_variance = KV.known_variance
	, AR.diff_between_edw_and_src = ISNULL(AR.diff_between_edw_and_src,0) - ISNULL(NV.diff_between_edw_and_src,0)
	from #NewVariance NV 
	join edw_staging.dbo.audit_result AR on AR.measure_key = NV.measure_key
	join EDW_Staging.dbo.audit_known_variance KV on AR.measure_key = KV.measure_key
	where AR.is_current = 1 
	and KV.is_active = 1;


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

