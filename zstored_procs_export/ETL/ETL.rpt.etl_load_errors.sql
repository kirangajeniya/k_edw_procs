-- Database: ETL
-- Schema: rpt
-- Procedure: etl_load_errors

    
CREATE PROCEDURE [rpt].[etl_load_errors]
    (
      @ps_user_id VARCHAR(100)
    )
AS /*      
 * Name:  rpt.etl_load_errors    
 * Author:  N Reilly      
 * Date:  2011-05-10    
 * Description: Returns details ssis errors
 * Revision:     
 * ****************************************************************************************************************/      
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
      
        SET @vs_object_name = 'etl.dbo.sysssislog'        
      
        SET @vdt_start_datetime = GETDATE()      
        SET @vn_proc_ID = @@PROCID       
        SET @vn_error = 0      
        SET @vn_rows_processed = 0       
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)        
      
      
        SET @vs_param_string = '<parameters>' + '</parameters>'      
        SET @vx_param_XML = CAST(@vs_param_string AS XML)      
      
 /*Put your code here*/      
      
		--SELECT TOP 5
		--		starttime ,
		--		endtime ,
		--		source ,
		--		message
		--FROM    etl.dbo.sysssislog
		--WHERE   1 = 1 
		--		AND EVENT = 'OnError'
		--		AND starttime > GETDATE() - 5.75
		--ORDER BY starttime ,
		--		source
				
        SELECT  StartTime ,
                StartTime AS endtime ,
                PackageName AS SOURCE ,
                Description AS message
        FROM    etl.audit.PackageExecutionLog
        WHERE   ETLLoadID = ( SELECT    MAX(ETLLoadID)
                              FROM      etl.audit.PackageExecutionLog
                              WHERE     PackageName IN ( 'MPKG_EDW',
                                                         'LG_Lloyds_Source_Extract_ATT_Mapping' )
                                        AND FailureTask IS NOT NULL
                            )
                AND Description IS NOT NULL      		
		
 /*Sproc Logging*/      
        SET @vn_rows_processed = @@ROWCOUNT      
        SET @vdt_end_datetime = GETDATE()      
      
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id    
    END 