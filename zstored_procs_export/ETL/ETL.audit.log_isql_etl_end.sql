-- Database: ETL
-- Schema: audit
-- Procedure: log_isql_etl_end


CREATE PROCEDURE [audit].[log_isql_etl_end]
    (
      @ps_table_name VARCHAR(75) ,
      @pn_row_count INT = NULL 
    )
AS 
    BEGIN

        SET NOCOUNT ON

-- If we don't have all of these then just get out of here
        IF @ps_table_name IS NULL
            BEGIN
                RETURN
            END


        DECLARE @vn_execute_time INT ,
            @vdt_start_datetime DATETIME ,
            @vn_isql_log_key INT,
            @vdt_end_datetime DATETIME = GETDATE() 

        BEGIN TRY

            SELECT  @vdt_start_datetime = start_time ,
                    @vn_isql_log_key = isql_log_key
            FROM    etl.audit.isql_etl_log
            WHERE   table_name = @ps_table_name
                    AND execute_time IS NULL 
		   
            SET @vn_execute_time = DATEDIFF(ms, @vdt_start_datetime,
                                            @vdt_end_datetime)
 
            UPDATE  etl.audit.isql_etl_log
            SET     execute_time = @vn_execute_time, rows = ISNULL(@pn_row_count,0)
            WHERE   isql_log_key = @vn_isql_log_key                     
	
        END TRY
        BEGIN CATCH

            RETURN

        END CATCH
    END
