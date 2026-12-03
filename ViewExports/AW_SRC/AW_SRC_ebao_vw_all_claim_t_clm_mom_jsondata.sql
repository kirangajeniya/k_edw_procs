CREATE   VIEW ebao.vw_all_claim_t_clm_mom_jsondata
AS

SELECT 
     [mom_jsondata_id]
     ,[api_name]
     ,[case_id]
     ,[wica_case_id]
     ,[claim_number]
     ,[json_payload]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([json_payload], 4000)) AS [json_payload_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_mom_jsondata]


