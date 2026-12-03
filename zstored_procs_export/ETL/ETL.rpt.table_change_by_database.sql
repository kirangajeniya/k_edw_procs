-- Database: ETL
-- Schema: rpt
-- Procedure: table_change_by_database


CREATE PROCEDURE rpt.table_change_by_database 
    (
      @ps_database_name VARCHAR(50),
      @ps_user_id VARCHAR(100) 
    )
AS /*  
 * Name:		table_change_by_database  
 * Author:		Neil Reilly  
 * Date:		2011-05-16
 * Description: Returns a delta for all tables for a given db.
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
  
        SET @vs_object_name = 'main_table_used_by_sproc'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>'
            + ISNULL('<parameter name="@ps_database_name" value = "'
                     + CAST(@ps_database_name AS VARCHAR) + '"/>', '')
            + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
        SELECT  t1.database_name ,
                t1.table_name ,
                t1.row_count as row_count_before,
                t2.row_count as row_count_after,
                t2.row_count - t1.row_count AS delta ,
                CASE WHEN t1.row_count = 0 THEN ABS((t2.row_count - t1.row_count) / 1.00 )
                WHEN t1.row_count != 0 THEN ABS(((t2.row_count - t1.row_count) / cast(t1.row_count AS decimal (12,2)) ) * 1 )
                end AS delta_percentage,
                t1.insert_datetime 
        FROM    etl.audit.table_tracking t1
                INNER JOIN etl.audit.table_tracking t2 ON t1.database_name = t2.database_name
                                                          AND t1.table_name = t2.table_name
                                                          AND t1.insert_day_key = t2.insert_day_key
                                                          - 1
        WHERE   1 = 1
                --AND t2.row_count - t1.row_count != 0
                --AND t1.row_count != 0
                AND t1.insert_day_key = (SELECT MAX(insert_day_key) -1 FROM etl.AUDIT.table_tracking )
                AND t1.database_name = @ps_database_name
		ORDER BY delta_percentage desc                
				
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id, @vs_object_name
    END   
