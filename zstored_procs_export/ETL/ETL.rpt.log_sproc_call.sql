-- Database: ETL
-- Schema: rpt
-- Procedure: log_sproc_call


CREATE PROCEDURE rpt.log_sproc_call
    (
      @pn_proc_ID INT = NULL ,
      @pdt_start_datetime DATETIME = NULL ,
      @pdt_end_datetime DATETIME = NULL ,
      @pn_row_count INT = NULL ,
      @pn_error_num INT = NULL ,
      @px_param_xml XML = NULL ,
      @ps_user_id VARCHAR(30),
      @vs_object_name VARCHAR(75) = NULL 
    )
AS 
    BEGIN

        SET NOCOUNT ON

-- If we don't have all of these then just get out of here
        IF @pn_proc_ID IS NULL
            OR @pdt_start_datetime IS NULL
            OR @pdt_end_datetime IS NULL 
            BEGIN
                RETURN
            END

        DECLARE @vn_execute_time INT
        DECLARE @vs_proc_name SYSNAME

        SET @vs_proc_name = OBJECT_NAME(@pn_proc_ID)

	-- If we don't have good value get out
        IF @vs_proc_name IS NULL 
            BEGIN
                RETURN
            END

        BEGIN TRY
            SET @vn_execute_time = DATEDIFF(ms, @pdt_start_datetime, @pdt_end_datetime)
 
            INSERT  INTO sproc_log
                    ( sproc_name ,
                      start_time ,
                      execute_time ,
                      rows ,
                      error_number ,
                      parameters ,
                      [system_user],
                      table_name
		        )
                    SELECT  @vs_proc_name ,
                            @pdt_start_datetime ,
                            @vn_execute_time ,
                            @pn_row_count ,
                            @pn_error_num ,
                            @px_param_xml ,
                            @ps_user_id,
                            @vs_object_name
                            
	
        END TRY
        BEGIN CATCH

            RETURN

        END CATCH
    END
