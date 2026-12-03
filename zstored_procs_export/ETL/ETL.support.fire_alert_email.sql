-- Database: ETL
-- Schema: support
-- Procedure: fire_alert_email


CREATE PROCEDURE [support].[fire_alert_email] 
    (
      @ps_job_name AS VARCHAR(250) = NULL,
      @ps_report_name AS varchar(250) = NULL
    )
AS 

 /*****************************************************************************
	**		Name:	support.fire_alert_email
	**		Desc:	This proc executes a report subsscription.
	**
	**		Date:		Author:			   Description:
	**		----------	-----------------  ---------------------------------------
  **		?	        ?                    Initial version.
	**		11/10/2014	Robert Mc Gonigle  Updated UAT SSRS server.
	**                                   Kanban 1267, AccuRev 1008, INC0174584, CCB #4271.
	**		11/12/2014	Robert Mc Gonigle  Updated to get appropriate job name column for
	**                                   the environment.
	**      16/01/2020  Jerry Fernandez  Update the Prod Server reference
	**		21/03/2024	Robert Mc Gonigle  Updated to use ssis-uat (AWNJTSSISSQL01) rather than kal-test (awnjtkali01).
	**		24/10/2024	Robert Mc Gonigle  Updated to use ssis-prd (awnjpssissql01) rather than kal-prod (awnjpkali01).
	******************************************************************************/
	
    BEGIN

        SET NOCOUNT ON        
        DECLARE @vs_sep AS CHAR(1) ,
            @vs_audience AS NVARCHAR(250) ,
            @vs_server_name AS VARCHAR(50) ,
            @vs_server_domain AS VARCHAR(50) ,
			--@ps_job_name AS VARCHAR(250) ,
            @vs_email_query AS VARCHAR(2000) ,
            @vs_alert_check_query AS VARCHAR(2000) ,
            @vb_alert_in_DEV AS BIT ,
            @vb_alert_in_UAT AS BIT ,
            @vb_alert_in_PROD AS BIT ,
            @vb_escalate AS BIT ,
            @vn_number_of_alerts INT ,
            @vs_message VARCHAR(200) ,
            @vn_etl_alerter_key INT ,
            @vs_report_job_name AS VARCHAR(250) 
		
       -- DECLARE @send_mail TABLE ( one INT )

        --SET @ps_job_name = 'master_package'

        UPDATE  etl.support.etl_alerter
        SET     number_of_consecutive_alerts = number_of_consecutive_alerts + 1 ,
                last_alert_datetime = GETDATE()
        WHERE   job_name = @ps_job_name
        
        SET @vs_server_domain = ( SELECT    domain
                                  FROM      etl.support.server_domain
                                )
                                
        SELECT  
		        @vn_etl_alerter_key = etl_alerter_key, 
                @vb_alert_in_DEV = alert_in_DEV ,
                @vb_alert_in_UAT = alert_in_UAT ,
                @vb_alert_in_PROD = alert_in_PROD ,
                @vn_number_of_alerts = number_of_consecutive_alerts,
                @vs_report_job_name = CASE WHEN @vs_server_domain = 'UAT' THEN reporting_job_id_uat ELSE reporting_job_id END
		--SELECT *
        FROM    etl.support.etl_alerter
        WHERE   job_name = @ps_job_name              
                          


           	                      
            
            IF EXISTS ( 
            SELECT 1 FROM (SELECT  CASE WHEN @vb_alert_in_DEV = 1
                                          AND @vs_server_domain = 'DEV' THEN 1
                                     WHEN @vb_alert_in_UAT = 1
                                          AND @vs_server_domain = 'UAT' THEN 1
                                     WHEN @vb_alert_in_PROD = 1
                                          AND @vs_server_domain = 'PRD'
                                     THEN 1
                                     ELSE NULL 
                                END AS alert_or_not)  AS a WHERE alert_or_not = 1 )
                                
                BEGIN

                    IF ( @vn_number_of_alerts IN (1,2) ) 
                        BEGIN
                            SELECT  @vs_audience = contact_email
                            FROM    etl.support.on_call_schedule s
                                    INNER JOIN support.contact c ON s.contact_key = c.contact_key
                            WHERE   s.period_start_datetime <= GETDATE()
                                    AND s.period_end_datetime > GETDATE()
							
                            --SET @vs_message = 'Sending alert to :'
							
                        END
                    ELSE 
                        IF ( @vn_number_of_alerts = 3 ) 
                            BEGIN
				
                                SELECT  @vb_escalate = CASE WHEN number_of_consecutive_alerts > 2
                                                            THEN 1
                                                            ELSE 0
                                                       END
                                FROM    etl.support.etl_alerter
                                WHERE   job_name = @ps_job_name

                                SELECT  etl_alerter_key ,
                                        contact_email
                                INTO    #maillist
                                FROM    etl.support.alert_audience a
                                        INNER JOIN etl.support.contact c ON a.contact_key = c.contact_key
                                WHERE   ( @vb_escalate = 1
                                          AND a.escalation_audience = 1
                                        )
                                        OR ( @vb_escalate = 0
                                             AND a.standard_audience = 1
                                           )


                                SELECT  --etl_alerter_key ,
                                        @vs_audience = LEFT(contact_emails,
                                                            LEN(contact_emails)
                                                            - 1) -- AS contact_emails
                                FROM    #maillist AS extern
                                        CROSS APPLY ( SELECT  contact_email
                                                              + ', '
                                                      FROM    #maillist AS intern
                                                      WHERE   extern.etl_alerter_key = intern.etl_alerter_key
                                                    FOR
                                                      XML PATH('')
                                                    ) pre_trimmed ( contact_emails )
                                GROUP BY etl_alerter_key ,
                                        contact_emails

                                --SET @vs_message = 'Sending escalation alert to :'                                         
                                           
				 
				 	
                            END

					--ELSE IF  ( @vn_number_of_alerts > 3 )
					--BEGIN
					--SET @vs_message = 'Already escalated ' 						
					--END
			
				IF (@vs_server_domain = 'UAT')
					BEGIN
					  --ssis-test
					  --AWNJTSSISSQL01
						EXEC AWNJTSSISSQL01.msdb..sp_start_job @job_name =  @vs_report_job_name , @output_flag =0 
					END

				IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC AWNJPSSISSQL01.msdb..sp_start_job @job_name =  @vs_report_job_name , @output_flag =0 
					END
				 

				 --PRINT @vs_message + @vs_audience      
			
                END    
			
            --IF NOT EXISTS ( SELECT  CASE WHEN @vb_alert_in_DEV = 1
            --                                  AND @vs_server_domain = 'DEV'
            --                             THEN 1
            --                             WHEN @vb_alert_in_UAT = 1
            --                                  AND @vs_server_domain = 'UAT'
            --                             THEN 1
            --                             WHEN @vb_alert_in_PROD = 1
            --                                  AND @vs_server_domain = 'PROD'
            --                             THEN 1
            --                             ELSE NULL
            --                        END ) 
            --    BEGIN
            --        SET @vs_message = 'Not alerting in current environment'
            --    END
				 
				
        END 

