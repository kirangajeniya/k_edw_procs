--view
CREATE   VIEW ebao.vw_all_claim_t_clm_wica_errorlog
AS

SELECT 
     [error_id]
     ,[category]
     ,[user_id]
     ,[date_time]
     ,[error_reason]
     ,[error_description]
     ,[api_name]
     ,[request_payload]
     ,[response_status]
     ,[response_payload]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([error_description], 4000)) AS [error_description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([request_payload], 4000)) AS [request_payload_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([response_payload], 4000)) AS [response_payload_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_wica_errorlog]
union all
SELECT 
     [error_id]
     ,[category]
     ,[user_id]
     ,[date_time]
     ,[error_reason]
     ,[error_description]
     ,[api_name]
     ,[request_payload]
     ,[response_status]
     ,[response_payload]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([error_description], 4000)) AS [error_description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([request_payload], 4000)) AS [request_payload_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([response_payload], 4000)) AS [response_payload_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_wica_errorlog]



