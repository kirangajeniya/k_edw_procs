-- Database: ETL
-- Schema: support
-- Procedure: get_audit_email_details


CREATE PROCEDURE [support].[get_audit_email_details] 
    (
      @ps_job_name AS VARCHAR(250) = NULL ,
      @ps_report_name AS VARCHAR(250) = NULL
    )
AS 
    BEGIN
    
        SET NOCOUNT ON        
        DECLARE @vs_sep AS CHAR(1) ,
            @vs_audience AS NVARCHAR(1550) ,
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
            @vn_etl_alerter_key INT,
            @vs_custom_subject VARCHAR(50)
        
        SELECT  @vn_etl_alerter_key = etl_alerter_key ,
                @vb_alert_in_DEV = alert_in_DEV ,
                @vb_alert_in_UAT = alert_in_UAT ,
                @vb_alert_in_PROD = alert_in_PROD ,
                @vn_number_of_alerts = number_of_consecutive_alerts,
                @vs_custom_subject = custom_subject
        FROM    etl.support.etl_alerter
        WHERE   job_name = @ps_job_name              
                          
        SET @vs_server_domain = ( SELECT    domain
                                  FROM      etl.support.server_domain
                                )

        BEGIN    
            
            IF EXISTS ( SELECT  CASE WHEN @vb_alert_in_DEV = 1
                                          AND @vs_server_domain = 'DEV' THEN 1
                                     WHEN @vb_alert_in_UAT = 1
                                          AND @vs_server_domain = 'UAT' THEN 1
                                     WHEN @vb_alert_in_PROD = 1
                                          AND @vs_server_domain = 'PRD'
                                     THEN 1
                                     ELSE NULL
                                END ) 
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
                                WHERE   a.etl_alerter_key = @vn_etl_alerter_key  and (( @vb_escalate = 1
                                          AND a.escalation_audience = 1
                                        )
                                        OR ( @vb_escalate = 0
                                             AND a.standard_audience = 1
                                           ) )  


                                SELECT  --etl_alerter_key ,
                                        @vs_audience = LEFT(contact_emails,
                                                            LEN(contact_emails)
                                                            - 1) -- AS contact_emails
                                FROM    #maillist AS extern
                                        CROSS APPLY ( SELECT  contact_email
                                                              + '; '
                                                      FROM    #maillist AS intern
                                                      WHERE   extern.etl_alerter_key = intern.etl_alerter_key
                                                    FOR
                                                      XML PATH('')
                                                    ) pre_trimmed ( contact_emails )                                                  
                                GROUP BY etl_alerter_key ,
                                        contact_emails

                                
                                           				 	
                            
                END
        END
        SELECT 
                @vs_audience AS email_to ,    
				CASE WHEN @vs_server_domain = 'DEV' THEN 'dev.edw@awac.com'
				WHEN @vs_server_domain = 'PRD' THEN 'production.edw@awac.com'
				WHEN @vs_server_domain = 'UAT' THEN 'uat.edw@awac.com'
				END AS email_from,
				CASE WHEN @vs_server_domain = 'DEV' THEN 'DEV ' + @vs_custom_subject 
				WHEN @vs_server_domain = 'PRD' THEN 'PRD ' + @vs_custom_subject 
				WHEN @vs_server_domain = 'UAT' THEN 'UAT ' + @vs_custom_subject 
				END AS email_subject 
    END			
