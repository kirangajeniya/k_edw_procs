-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_Edw_buildstatus2



CREATE PROCEDURE [dbo].[usp_email_Edw_buildstatus2] @Rtval INT OUTPUT
AS
    SET NOCOUNT ON; 

   
        
    

    IF OBJECT_ID('DBO.tmp_build_2_status') IS NOT NULL
        DROP TABLE dbo.tmp_build_2_status;
               
    CREATE TABLE dbo.tmp_build_2_status
        (
          [run_time] [INT] NULL ,
          [process_name] [VARCHAR](100) NOT NULL ,
          [destination_database] [VARCHAR](50) NULL ,
          [process_sequence_number] [INT] NOT NULL ,
          [process_start_datetime] [DATETIME] NULL ,
          [process_end_datetime] [DATETIME] NULL ,
          [is_running] [INT] NULL ,
          [worker_pkg_no] [INT] NULL
        );
				
 

        
 
    INSERT  INTO dbo.tmp_build_2_status
            EXEC ETL.rpt.where_is_the_build_2; 

    ALTER TABLE dbo.tmp_build_2_status  ADD   [SQLErrorMessage] NVARCHAR(MAX) DEFAULT NULL; 
    UPDATE  S
    SET     S.SQLErrorMessage = E.SQLErrorMessage
    FROM    dbo.tmp_build_2_status S
            INNER JOIN ETL.dbo.error_log E ON S.process_name = E.process_name
                                              AND E.date_time_inserted > S.process_start_datetime; 
    IF EXISTS ( SELECT  1
                FROM    dbo.tmp_build_2_status )
        BEGIN 
            DECLARE @html NVARCHAR(MAX);
            DECLARE @subject NVARCHAR(200);
            SET @subject = 'EDW Build_2_status At' + @@SERVERNAME;
            EXEC spQueryToHtmlTable @html = @html OUTPUT,
                @query = N'SELECT * FROM DBO.tmp_build_2_status',
                @orderBy = N'ORDER BY is_running desc';
 

            EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
                @recipients = 'Sekhar.Mandava@awacservices.com;Neil.Reilly@awacservices.com',
                @subject = @subject, @body = @html, @body_format = 'HTML',
                @query_no_truncate = 1, @attach_query_result_as_file = 0;
        END;
       
		  
    IF OBJECT_ID('DBO.tmp_build_2_status') IS  NULL
        BEGIN
            SET @Rtval = 2; 
				   
            RETURN @Rtval;
 
        END;
    ELSE
        BEGIN 
				 
            SET @Rtval = -2;  
				  
            RETURN @Rtval;
        END;