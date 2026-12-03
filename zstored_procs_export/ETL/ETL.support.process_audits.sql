-- Database: ETL
-- Schema: support
-- Procedure: process_audits


CREATE PROC [support].[process_audits]
AS 
 /*****************************************************************************
	**		Name:	support.process_audits
	**		Desc:	This proc executes SSRS reports (using subscriptions).
	**          It is called by sql agent job 'etl.alerting' which lives on the dw servers
	**          and executes every 5 minutes.
	**
	**		Date:		Author:			   Description:
	**		----------	-----------------  ---------------------------------------
  **		?	        ?                    Initial version.
	**		11/10/2014	Robert Mc Gonigle  Updated UAT SSRS server.
	**                                   Kanban 1267, AccuRev 1008, INC0174584, CCB #4271.
	**		11/12/2014	Robert Mc Gonigle  Updated to get appropriate job name column for
	**                                   the environment.
	**      15/01/2020  Jerry Fernandez  Updated the Prod Server name to point to the new server
	**		21/03/2024	Robert Mc Gonigle  Updated to use ssis-uat (AWNJTSSISSQL01) rather than kal-test (awnjtkali01).
	**		24/10/2024	Robert Mc Gonigle  Updated to use ssis-prd (AWNJPSSISSQL01) rather than kal-prod (awnjpkali01).
	******************************************************************************/
    BEGIN 
    
        DECLARE @etl_alerter_key AS INT ,
            @job_name AS VARCHAR(100) ,
            @vdt_response_datetime AS DATETIME ,
            @alert_check_query AS VARCHAR(2000) ,
            @report_job_id AS VARCHAR(200) ,
            @audit_interval AS INT,
			@vs_server_domain AS VARCHAR(50) 
	
	
        DECLARE @send_mail TABLE ( one INT ) 

		        SET @vs_server_domain = ( SELECT    domain
                                  FROM      etl.support.server_domain
                                )

        DECLARE audit_cursor CURSOR
        FOR

            SELECT  etl_alerter_key ,
                    job_name ,
                    alert_check_query ,
                    -- Get the appropriate job name column for the environment
                    CASE WHEN @vs_server_domain = 'UAT' THEN reporting_job_id_uat ELSE reporting_job_id END AS reporting_job_id ,
                    audit_interval
                    -- select *
            FROM    etl.support.etl_alerter
            WHERE   ( 1=1 
					  --AND next_audit_datetime IS NOT NULL
                      AND next_audit_datetime < GETDATE()
					  AND audit_interval != 0
					  AND ACTIVE = 'Y'
					AND CASE WHEN @vs_server_domain = 'UAT' AND alert_in_UAT = 0 THEN 1 ELSE 0 END = 0
                    )
                    OR schedule_override = 1

        OPEN audit_cursor   
        FETCH NEXT FROM audit_cursor INTO @etl_alerter_key, @job_name,
            @alert_check_query, @report_job_id, @audit_interval

        WHILE @@FETCH_STATUS = 0 
            BEGIN   
                      
                DELETE  @send_mail   
                      
                IF ( @alert_check_query = '' ) 
                    BEGIN
                    	
                IF (@vs_server_domain = 'UAT')
					BEGIN
						EXEC AWNJTSSISSQL01.msdb..sp_start_job @job_name =  @report_job_id , @output_flag =0 
					END

				IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC AWNJPSSISSQL01.msdb..sp_start_job @job_name =  @report_job_id , @output_flag =0 
					END 
                     
                        UPDATE  etl.support.etl_alerter
                        SET     last_audit_datetime = GETDATE() ,
                                next_audit_datetime = DATEADD(MINUTE,
                                                              @audit_interval,
                                                              GETDATE()) ,
                                schedule_override = 0
                        WHERE   etl_alerter_key = @etl_alerter_key 	
						
                    END
                ELSE 
                    BEGIN
     	
                        INSERT  @send_mail
                                EXEC ( @alert_check_query
                                    )
        
                        IF EXISTS ( SELECT  *
                                    FROM    @send_mail ) 
                            BEGIN    
			
				
                IF (@vs_server_domain = 'UAT')
					BEGIN
						EXEC AWNJTSSISSQL01.msdb..sp_start_job @job_name =  @report_job_id , @output_flag =0 
					END

				IF (@vs_server_domain = 'PRD')
					BEGIN
						EXEC AWNJPSSISSQL01.msdb..sp_start_job @job_name =  @report_job_id , @output_flag =0 
					END 
                     
                                UPDATE  etl.support.etl_alerter
                                SET     last_audit_datetime = GETDATE() ,
                                        next_audit_datetime = DATEADD(MINUTE,
                                                              @audit_interval,
                                                              GETDATE()) ,
															  last_alert_datetime = GETDATE(),
                                        schedule_override = 0
                                WHERE   etl_alerter_key = @etl_alerter_key 	
			
                            END

                        IF NOT EXISTS ( SELECT  *
                                    FROM    @send_mail ) 
                            BEGIN    
	         
								UPDATE  etl.support.etl_alerter
                                SET     last_audit_datetime = GETDATE() ,
                                        next_audit_datetime = DATEADD(MINUTE,
                                                              @audit_interval,
                                                              GETDATE()) 
                                WHERE   etl_alerter_key = @etl_alerter_key 	
			
							END                           
		


                    END		

                FETCH NEXT FROM audit_cursor INTO @etl_alerter_key, @job_name,
                    @alert_check_query, @report_job_id, @audit_interval
            END   


        CLOSE audit_cursor   
        DEALLOCATE audit_cursor   
    END

