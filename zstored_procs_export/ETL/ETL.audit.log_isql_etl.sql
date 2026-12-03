-- Database: ETL
-- Schema: audit
-- Procedure: log_isql_etl


CREATE PROCEDURE audit.log_isql_etl
    (
      @pdt_start_datetime DATETIME = NULL ,
      @pdt_end_datetime DATETIME = NULL ,
      @pn_row_count INT = NULL ,
      @ps_table_name VARCHAR(75) = NULL 
    )
AS 
    BEGIN

        SET NOCOUNT ON

-- If we don't have all of these then just get out of here
        IF @ps_table_name IS NULL
            OR @pdt_start_datetime IS NULL
            OR @pdt_end_datetime IS NULL 
            BEGIN
                RETURN
            END

        DECLARE @vn_execute_time INT

        BEGIN TRY
            SET @vn_execute_time = DATEDIFF(ms, @pdt_start_datetime, @pdt_end_datetime)
 
            INSERT  INTO audit.isql_etl_log
                    ( table_name ,
                      start_time ,
                      execute_time ,
                      rows 		        )
                    SELECT  @ps_table_name ,
                            @pdt_start_datetime ,
                            @vn_execute_time ,
                            @pn_row_count 
	
        END TRY
        BEGIN CATCH

            RETURN

        END CATCH
    END
