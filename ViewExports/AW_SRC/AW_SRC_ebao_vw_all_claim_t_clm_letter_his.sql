CREATE   VIEW ebao.vw_all_claim_t_clm_letter_his
AS

SELECT 
     [letter_his_id]
     ,[letter_name]
     ,[file_type]
     ,[client_id]
     ,[content_type]
     ,[case_id]
     ,[file_name]
     ,[r_drive_file_path]
     ,[task_id]
     ,[type]
     ,[claim_no]
     ,[generated_time]
     ,[i_report_routed__date]
     ,[assessment_type]
     ,[claim_handler_email]
     ,[claim_handler_name]
     ,[user_id]
     ,[generated_date]
     ,[s3_url]
     ,[status]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([s3_url], 4000)) AS [s3_url_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_letter_his]

