-- Database: ETL
-- Schema: rpt
-- Procedure: insight_audit


CREATE PROCEDURE [rpt].[insight_audit]
AS
 /*****************************************************************************
	**		Name:	rpt.insight_audit
	**		Desc:	This procedure outputs the latest audit.AuditResults data in a format
	**          suitable for reporting.
	**
	**		Tables:  
	**			audit.AuditResults
  **
	**
	**		Date:		    Author:			       Description:
	**		----------	-----------------  ---------------------------------------
	**		05/14/2014	Robert Mc Gonigle  Initial version.
	**                                   Kanban #718. AccuRev 657. INC0157294, CCB #3605.
  **		06/24/2014  Robert Mc Gonigle  Added EDW_PREPROD audit fields.	
  **		11/12/2014  Robert Mc Gonigle  Commented out field not available yet.
	**
	******************************************************************************/
  BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  
        DECLARE @vs_sproc_name VARCHAR(500)  
        DECLARE @vs_object_name VARCHAR(75)  
        DECLARE @vs_user_message VARCHAR(8000)  
  
        DECLARE @vn_error INT  
        DECLARE @vn_error_severity INT  
        DECLARE @vn_error_state INT  
  
/*Sproc Logging*/  
        DECLARE @vdt_start_datetime DATETIME   
        DECLARE @vdt_end_datetime DATETIME   
        DECLARE @vn_proc_ID INT  
        DECLARE @vn_rows_processed INT  
        DECLARE @vs_param_string VARCHAR(MAX)  
        DECLARE @vx_param_XML XML 
         
/*Template variables END*/  
  
        SET @vs_object_name = 'audit.PackageExecutionLog'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>' + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
        /*Put your code here*/
        DECLARE @LatestRun datetime
        SELECT @LatestRun = MAX([audit_datetime]) FROM [ETL].[audit].[audit_results]
        
        SELECT [audit_datetime]
              ,[measure_group_name]
              ,[measure_type_name]
              ,[source_system_name]
              ,[insight_current]
              ,[insight_historic]
              ,[diff_between_insight_current_and_insight_historic]
              ,[known_variance]
              ,[actual_diff_between_insight_current_and_insight_historic]
              ,[audit_current_historic_passed]
              ,[insight_current_again]
              ,[src_current]
              ,[diff_between_insight_current_and_src_current]
              ,[audit_current_src_passed]
	            --,[edw_darwin]
	            --,[src_darwin]
	            --,[diff_between_edw_darwin_and_src_darwin]
	            --,[audit_edw_darwin_src_darwin_passed]
	            --,[edw_genius]
	            --,[src_genius]
	            --,[diff_between_edw_genius_and_src_genius]
	            --,[audit_edw_genius_src_genius_passed]
          FROM [ETL].[audit].[audit_results]
          WHERE [audit_datetime] = @LatestRun
          ORDER BY measure_group_name, measure_type_name, source_system_name

    END   

