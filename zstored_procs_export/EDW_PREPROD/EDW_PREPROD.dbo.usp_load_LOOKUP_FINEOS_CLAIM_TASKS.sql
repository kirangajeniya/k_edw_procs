-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_FINEOS_CLAIM_TASKS




CREATE PROCEDURE dbo.usp_load_LOOKUP_FINEOS_CLAIM_TASKS
AS


	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_FINEOS_CLAIM_TASKS

INSERT INTO EDW_PREPROD.dbo.LOOKUP_FINEOS_CLAIM_TASKS(
   UCR
  ,UMR
  ,TASKTYPENAME
  ,creationdate
  ,TASKSTATUS
  ,TARGETDATE
  ,USERNAME
  ,Task_in_Dept
  ,Case_Type
  ,claim_ref
) 
select 
tcd.UCR,
tce.UMR,
TASKTYPENAME, 
creationdate, 
TASKSTATUS, 
TARGETDATE, 
USERNAME,
LatestAssignedDepartmentForTask 'Task_in_Dept', 
tt.Name 'Case_Type',
obclaim.claim_ref
from 
aw_src.fineos.vLMTaskCaseReport
join aw_src.fineos.toccase tc on tc.i = ResultingFromCase and tc.c = 11605 -- c value of toccase is 11605
join aw_src.fineos.TOCCaseType tt on tt.I = tc.I_OCCASTYP_Cases and tt.C = tc.C_OCCASTYP_Cases
join aw_src.fineos.TOLClaim tclm on tclm.I_OCCASE_ClaimCase = tc.I and tclm.C_OCCASE_ClaimCase = tc.c
join aw_src.fineos.TLondonMktsCaseExtension tce on tce.I_OCCASE_TheCase = tc.I and tce.C_OCCASE_TheCase = tc.c
join aw_src.fineos.TLondonMktsClaimDetails tcd on tcd.I_CLM_Claim = tclm.I and tcd.C_CLM_Claim = tclm.C 
join aw_src.fineos.TODomainInstance toff on toff.I = tcd.OfficeID and toff.I_ODOM_Insts = 2449
join (select distinct sClaimReference as claim_ref, sUCR as UCR from src_lloyds_db.dbo.Claim) as obclaim on obclaim.ucr=tcd.ucr

	
            

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

