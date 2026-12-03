CREATE   VIEW ebao.vw_all_claim_t_clm_injury_mom
AS

SELECT 
     [injury_mom_id]
     ,[update_mom_id]
     ,[in_code]
     ,[in_oth]
     ,[in_body_parts]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_injury_mom]

