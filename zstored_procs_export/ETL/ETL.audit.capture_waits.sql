-- Database: ETL
-- Schema: audit
-- Procedure: capture_waits

CREATE PROCEDURE audit.capture_waits
AS 
    BEGIN

        SET NOCOUNT ON ;


        DECLARE @open_queries TABLE
            (
              cpu_time INT ,
              logical_reads INT ,
              session_id INT
            )
        INSERT  INTO @open_queries
                ( cpu_time ,
                  logical_reads ,
                  session_id
                )
                SELECT  r.cpu_time ,
                        r.logical_reads ,
                        r.session_id
                FROM    sys.dm_exec_sessions AS s
                        INNER JOIN sys.dm_exec_requests AS r ON s.session_id = r.session_id
                                                              AND s.last_request_start_time = r.start_time
                WHERE   is_user_process = 1
                        AND s.session_id <> @@SPID

        WAITFOR DELAY '00:00:01'

        INSERT  INTO ETL.audit.waits
                SELECT  SUBSTRING(h.text, ( r.statement_start_offset / 2 ) + 1,
                                  ( ( CASE r.statement_end_offset
                                        WHEN -1 THEN DATALENGTH(h.text)
                                        ELSE r.statement_end_offset
                                      END - r.statement_start_offset ) / 2 )
                                  + 1) AS sql_command ,
                        r.cpu_time - t.cpu_time AS CPU_diff ,
                        r.logical_reads - t.logical_reads AS read_diff ,
                        r.wait_type ,
                        r.wait_time ,
                        r.last_wait_type ,
                        r.wait_resource ,
                        r.command AS command_type ,
                        DB_NAME(r.database_id) AS database_name ,
                        r.blocking_session_id ,
                        r.granted_query_memory ,
                        r.session_id ,
                        r.reads ,
                        r.writes ,
                        r.row_count ,
                        s.[host_name] ,
                        s.program_name ,
                        s.login_name ,
                        GETDATE() AS insert_datetime ,
                        CAST (0 AS BIT) AS retain
                FROM    sys.dm_exec_sessions AS s
                        INNER JOIN sys.dm_exec_requests AS r ON s.session_id = r.session_id
                                                              AND s.last_request_start_time = r.start_time
                        LEFT JOIN @open_queries AS t ON t.session_id = s.session_id
                        CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) h
                WHERE   is_user_process = 1
                        AND s.session_id <> @@SPID
                ORDER BY 3 DESC


        UPDATE  ETL.audit.waits
        SET     retain = 1
        FROM    ETL.audit.waits w
                INNER JOIN ( SELECT --insert_datetime ,
                                    wait_type ,
                                    session_id ,
                                    sql_command ,
                                    COUNT(*) AS alert_measure
                             FROM   ETL.audit.waits
                             WHERE  1 = 1
                                    AND wait_type IS NOT NULL
                                    AND insert_datetime > DATEADD(MINUTE, -7,
                                                              GETDATE())
                             GROUP BY --insert_datetime ,
                                    wait_type ,
                                    session_id ,
                                    sql_command
                             HAVING COUNT(*) > 2
                           ) AS h ON 1 = 1 
							 --AND w.insert_datetime = h.insert_datetime
                                     AND w.wait_type = h.wait_type
                                     AND w.session_id = h.session_id
                                     AND w.sql_command = h.sql_command
        WHERE   insert_datetime > DATEADD(MINUTE, -7, GETDATE())

        DELETE  ETL.audit.waits
        WHERE   insert_datetime < DATEADD(MINUTE, -7, GETDATE())
                AND retain = 0
        

    END
