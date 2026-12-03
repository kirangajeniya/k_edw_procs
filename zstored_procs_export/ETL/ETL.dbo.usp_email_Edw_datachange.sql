-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_Edw_datachange


CREATE PROCEDURE dbo.usp_email_Edw_datachange
AS
    SET NOCOUNT ON; 
   
    BEGIN;
     
        
        /*WITH    total
                  AS ( SELECT   source_key ,
                                policy_level ,
                                COUNT(*) number_of_rows
                       FROM     EDW_PREPROD.cognos.map_policy
                       WHERE    load_into_mpd = 0
                       GROUP BY source_key ,
                                policy_level
                     ),
                delta
                  AS ( SELECT   source_key ,
                                policy_level ,
                                COUNT(*) number_of_rows
                       FROM     EDW_PREPROD.cognos.map_policy
                       WHERE    load_into_mpd = 1
                       GROUP BY source_key ,
                                policy_level
                     )*/
		   --logic to be changed, as we run the map_policy for each source separately
		   WITH    total
                  AS ( SELECT   source_key ,
                                policy_level ,
                                COUNT(*) number_of_rows
                       FROM     EDW_PREPROD.cognos.map_policy WITH(NOLOCK)
                       WHERE    insert_datetime < (SELECT start_datetime FROM etl..etl_run_control_edw2 WHERE source_key=-1)
                       GROUP BY source_key ,
                                policy_level
                     ),
                delta
                  AS ( SELECT   source_key ,
                                policy_level ,
                                COUNT(*) number_of_rows
                       FROM     EDW_PREPROD.cognos.map_policy WITH(NOLOCK)
                       WHERE    insert_datetime >= (SELECT start_datetime FROM etl..etl_run_control_edw2 WHERE source_key=-1)
                       GROUP BY source_key ,
                                policy_level)
			INSERT  INTO dbo.tbl_Datachange_log
                    SELECT  t.source_key ,
                            t.policy_level ,
                            ( CAST(( ISNULL(d.number_of_rows, 0.00) ) AS MONEY)
                              / CAST(t.number_of_rows AS MONEY) ) * 100.00 AS percentage_of_change ,
                            GETDATE() AS CHANGEASOFFDATE,
							d.number_of_rows AS no_of_rows_effected
                    FROM    total t
                            LEFT JOIN delta d ON d.policy_level = t.policy_level
                                                 AND d.source_key = t.source_key
                    ORDER BY 1 ,
                            2; 

			 
        IF EXISTS ( SELECT  1
                    FROM    dbo.tbl_Datachange_log
                    WHERE   CHANGEASOFFDATE > GETDATE() - .01 )
            BEGIN 
                DECLARE @html NVARCHAR(MAX);
                DECLARE @subject NVARCHAR(200);
                SET @subject = 'EDW Build_Data change Log' + @@SERVERNAME;
                EXEC spQueryToHtmlTable @html = @html OUTPUT,
                    @query = N'SELECT * from DBO.tbl_Datachange_log WHERE CHANGEASOFFDATE > GETDATE()-.01',
                    @orderBy = N'ORDER BY 1';
 

                EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
                    @recipients = 'EDW-SQL@awacgbl.com',
                    @subject = @subject, @body = @html, @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0;
            END;
       
		  
    END;
