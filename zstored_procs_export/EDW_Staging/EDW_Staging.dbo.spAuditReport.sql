-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: spAuditReport


--exec edw_staging.[dbo].[spAuditReport]

CREATE PROCEDURE dbo.spAuditReport
AS 

	/*****************************************************************************
	**		Name:	dbo.spAuditReport
	**		Desc:	generates daily audit report. Called by dw.run_result_checker job.

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/3/12		rmm				changed to template
	**      01/3/13     mas				changed the sign for Procede SUB/SAL loss transactions 
	**		01/24/13    mas				Added Procede ceded Genius
			1/30/13		vbade			filtering dragon by source fix for procede
										Also fixed Genius Source Query to flip signs for SUB/SAL
			1/31/13		mas             Added multi-currency handling for Procede Dragon
			2/26/13     tq				Added Genius changes for PRG, MGT, LIO
	**      05/08/13	mas				Do not include Procede cash write-offs in the loss counts
	**      07/29/13	tq				Added logic for LIN Lead Insurer Inwards Addition 
	**      10/09/13	tp				Added ceded loss alae paid and reserve offset amts for darwin
	**      11/03/13	tp				Added premium offset amt for darwin
  **		  09/05/14	Robert Mc Gonigle  Moved known variance values to dedicated table.
	**                                   Kanban #1227. AccuRev #906. INC0168965, CCB #4042.
  **		  03/12/15	Robert Mc Gonigle  Added Openbox premium.
	**                                   AccuRev #1323. INC0194152, CCB #4909.
  **		  03/26/15	Robert Mc Gonigle  Added Genius variances to output.
	**                                   AccuRev #1349. INC0194152, CCB #4909.
  **		  04/01/15	Robert Mc Gonigle  Allow for +/- 1 dollar in openbox premium audit.
	**                                   AccuRev #1357. INC0198836, CCB #4968.	
  **		  04/17/15	Robert Mc Gonigle  Include missing known variances.
	**                                   AccuRev #1382. INC0201474, CCB #5027.
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/15/2015  Robert Mc Gonigle  The .Net application (EDW_ResultCheck.exe)
  **                                   called by the dw.run_result_checker job
  **                                   expects to find the word 'passed' in the
  **                                   output of this proc if the email subject is
  **                                   to be set to success.
  **                                   'Passed' must be in the correct case.
	**                                   AccuRev #1476. INC0212700, CCB #5203.
  **	  07/07/2015  Robert Mc Gonigle  Updated to do nothing. Code now moved to:
  **                                   edw_staging.dbo.audit_calculate_measures
  **                                   edw_staging.dbo.audit_report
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

	  SELECT 'Audit details are now provided in a different report. Contact EDW team for details.' AS Result
	  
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

