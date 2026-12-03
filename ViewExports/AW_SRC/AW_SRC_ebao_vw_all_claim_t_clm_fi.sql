--view
CREATE   VIEW ebao.vw_all_claim_t_clm_fi
AS

SELECT 
     [fi_id]
     ,[object_id]
     ,[fi_status]
     ,[damage_type]
     ,[fi_remark]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[fi_investigator_name]
     ,[fi_investigator_tel]
     ,[remark1]
     ,[remark2]
     ,[fi_party_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([fi_remark], 4000)) AS [fi_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([remark1], 4000)) AS [remark1_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([remark2], 4000)) AS [remark2_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_fi]
union all
SELECT 
     [fi_id]
     ,[object_id]
     ,[fi_status]
     ,[damage_type]
     ,[fi_remark]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[fi_investigator_name]
     ,[fi_investigator_tel]
     ,[remark1]
     ,[remark2]
     ,[fi_party_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([fi_remark], 4000)) AS [fi_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([remark1], 4000)) AS [remark1_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([remark2], 4000)) AS [remark2_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_fi]



