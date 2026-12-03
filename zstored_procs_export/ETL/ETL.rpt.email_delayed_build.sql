-- Database: ETL
-- Schema: rpt
-- Procedure: email_delayed_build



CREATE PROC [rpt].[email_delayed_build] (
															@time_due varchar (20)

														) AS

SET NOCOUNT ON;

----------- VARIABLE DECLARATIONS -----------


DECLARE @vn_email_subject varchar(max)						-- email subject heading
DECLARE @vn_email_body varchar(max)							-- email contents
DECLARE @vd_todays_date varchar(12)	

SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)

										SET @vn_email_subject = 'EDW Build Status - ' + @vd_todays_date
										SET @vn_email_body = 'ETA for build today is approx : ' + @time_due

			  							EXEC msdb.dbo.sp_send_dbmail 
													@recipients='EDWClaimsOpsAlerts@awac.com'
													,@blind_copy_recipients = 'elaine.coyne@awacservices.com'
													,@profile_name = 'AWACGBL_EDW'
													,@subject = @vn_email_subject
													,@body = @vn_email_body
													,@body_format = 'HTML' ;	
													;	

								  

								
