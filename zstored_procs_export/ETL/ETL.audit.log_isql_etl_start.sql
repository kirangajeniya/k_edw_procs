-- Database: ETL
-- Schema: audit
-- Procedure: log_isql_etl_start


CREATE PROCEDURE [audit].[log_isql_etl_start]
    (
      @ps_table_name VARCHAR(75) = NULL 
    )
AS 
    BEGIN

        SET NOCOUNT ON

-- If we don't have all of these then just get out of here
        IF @ps_table_name IS NULL 
            BEGIN
                RETURN
            END

        BEGIN TRY


            DECLARE @vdt_start_datetime DATETIME = GETDATE()

            INSERT  INTO audit.isql_etl_log
                    ( table_name ,
                      start_time 
                    )
                    SELECT  @ps_table_name ,
                            @vdt_start_datetime 
                            
        END TRY
        BEGIN CATCH

            RETURN

        END CATCH
    END
