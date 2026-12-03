-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: spResultCheck



CREATE PROCEDURE dbo.spResultCheck (	@Status VARCHAR(20) OUTPUT,
									@AsAtDate VARCHAR(50) OUTPUT)
AS 

	/*****************************************************************************
	**		Name:	dbo.spResultCheck

	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**		12/28/12	  rmm				         proc template
  **	  07/07/2015  Robert Mc Gonigle  Updated so that the build date is recorded
  **                                   even if the audit result was a warning.
	**                                   AccuRev #1536. INC0217358, CCB #5282.
  **	  07/10/2015  Robert Mc Gonigle  Changed so that both parameters are output
  **                                   parameters. The goal being that the EDW_ResultCheck
  **                                   .Net application will call this proc to GET the
  **                                   result of the audit, rather than SET it.
  **                                   spResultCheck will be called by edw_staging.dbo.check_audit_pass
  **                                   to SET the result of the audit.
  **                                   AccuRev #1536. INC0217358, CCB #5282.	
  **	  08/21/2019  Tom Pickrell Add code for mini build package
  **	  04/25/2025  Vl.Savchuk		Update the build info
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
	DECLARE @dtETL SMALLDATETIME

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
        @vs_object_name VARCHAR(50) ,
        @vdt_starttime_MPKG_EDW DATETIME ,
        @vdt_starttime_MPKG_EDW_MINI_BUILD DATETIME 

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
		SELECT @vdt_starttime_MPKG_EDW = isnull(max(StartTime),'2001-01-01 00:00:00.000')
		  FROM [ETL].[audit].[PackageExecutionLog]
		  where PackageName = 'MPKG_EDW';
  
		SELECT @vdt_starttime_MPKG_EDW_MINI_BUILD = isnull(max(StartTime),'2000-01-01 00:00:00.000')
		  FROM [ETL].[audit].[PackageExecutionLog]
		  where PackageName = 'MPKG_EDW_MINI_BUILD';
  
		if @vdt_starttime_MPKG_EDW_MINI_BUILD > @vdt_starttime_MPKG_EDW
			begin
				SELECT @dtETL=case when DATEPART(hour,GETDATE()) > 14 then edw_staging.dbo.getformatteddatenotime(DATEADD(DAY, 0, GETDATE()))
				else edw_staging.dbo.getformatteddatenotime(DATEADD(DAY, -1, GETDATE())) end
			end
		else
			begin
				SELECT @dtETL=edw_staging.dbo.getformatteddatenotime(DATEADD(DAY, -1, GETDATE()))
			end;

IF @Status='Success'
   BEGIN
	-- Update status
	UPDATE edw_staging.dbo._ETLControl
	SET ETLData = 'Success' ,
	LastUpdated=GETDATE()
	WHERE ETLKey='Build_Status'

	-- Update data current as at
	UPDATE edw_staging.dbo._ETLControl
	SET ETLData = @dtETL,
	LastUpdated=GETDATE()
	WHERE ETLKey='Build_Date'

	-- Update builds count
	EXEC ETL.build.UpdateBuildInfo

   END

IF @Status='Warning'
   BEGIN
	UPDATE edw_staging.dbo._ETLControl
	SET ETLData = 'Warning' ,
	LastUpdated=getdate()
	WHERE ETLKey='Build_Status'
	
		-- Update data current as at
	UPDATE edw_staging.dbo._ETLControl
	SET ETLData = @dtETL,
	LastUpdated=GETDATE()
	WHERE ETLKey='Build_Date'

	-- Update builds count
	EXEC ETL.build.UpdateBuildInfo

   END

IF @Status='Failure'
   BEGIN
	UPDATE edw_staging.dbo._ETLControl
	SET ETLData = 'Failure' ,
	LastUpdated=getdate()
	WHERE ETLKey='Build_Status'
   END

--NR update scoreboard

IF @Status='Success'
   BEGIN

   UPDATE etl.audit.scoreboard SET audit_failed = 0 WHERE audit_failed IS NULL 

   END

IF @Status='Warning'
   BEGIN

   UPDATE etl.audit.scoreboard SET audit_failed = 1 WHERE audit_failed IS NULL 

   END

IF @Status='Failure'
   BEGIN

   UPDATE etl.audit.scoreboard SET audit_failed = 1 WHERE audit_failed IS NULL 
	
   END

SELECT @AsAtDate=CONVERT(VARCHAR(50),CAST(etlData AS SMALLDATETIME),107) FROM edw_staging.dbo._etlcontrol WHERE etlKey='Build_Date'
SELECT @Status=CONVERT(VARCHAR(20),etlData) FROM edw_staging.dbo._etlcontrol WHERE etlKey='Build_Status'
						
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

