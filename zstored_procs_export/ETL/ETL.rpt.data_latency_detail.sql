-- Database: ETL
-- Schema: rpt
-- Procedure: data_latency_detail


CREATE PROCEDURE [rpt].[data_latency_detail]
    (
	  @ps_proccess VARCHAR(128),
	  @ps_used_id VARCHAR(100)   
    )
AS /*  
 * Name:		rpt.data_latency_detail  
 * Author:		Neil Reilly	  
 * Date:		2011-02-09
 * Description: Returns the data_datetimes and latency periods for a given process / group
 * Revision:	
 * ****************************************************************************************************************/  
    BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  
        DECLARE @vs_data_latency_detail VARCHAR(500)  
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
  
        SET @vs_object_name = 'etl_controller'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_data_latency_detail = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>'
            + ISNULL('<parameter name="@ps_proccess" value = "'
                     + CAST(@ps_proccess AS VARCHAR) + '"/>', '')
            --+ ISNULL('<parameter name="@p_param_2" value = "'
            --         + CAST(@p_param_2 AS VARCHAR) + '"/>', '')
            + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
  
          DECLARE @v_grace_period TIME ,
            @v_expected_latency DATETIME ,
            @v_dt DATETIME ,
            @v_data_datetime DATETIME ,
            @v_alert_datetime DATETIME      
      
          SELECT    * , DATEDIFF(MINUTE,alert_datetime,getDATE()) AS latency_minutes
          FROM      ( SELECT    et.process_name ,
                                MIN(data_datetime) AS data_datetime ,
                                MIN(data_datetime) + ISNULL(lcp.latency_period,
                                                            lcg.latency_period)
                                + ISNULL(lcp.grace_period, lcg.grace_period) AS alert_datetime                                
                                
                      FROM      dbo.etl_controller et
                                LEFT JOIN dbo.latency_controller lcp ON et.process_name = lcp.etl_process_name
                                LEFT JOIN dbo.latency_controller lcg ON et.group_name = lcg.etl_group_name
                      WHERE     ISNULL(lcp.etl_process_name,
                                       lcg.etl_group_name) = @ps_proccess
                                AND error_number IS NOT NULL
                                AND data_datetime IS NOT NULL
                      GROUP BY  et.process_name ,
                                lcp.grace_period ,
                                lcp.latency_period ,
                                lcg.grace_period ,
                                lcg.latency_period
                    ) AS res       
  
  
		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime, @vdt_end_datetime,
            @vn_rows_processed, @vn_error, @vx_param_XML , @ps_used_id, @vs_object_name
    END   
