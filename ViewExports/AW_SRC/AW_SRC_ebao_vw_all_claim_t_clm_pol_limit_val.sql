--view
CREATE   VIEW ebao.vw_all_claim_t_clm_pol_limit_val
AS

SELECT 
     [limit_value_id]
     ,[limit_id]
     ,[limit_value]
     ,[value_type]
     ,[mode_type]
     ,[is_allowance]
     ,[unit_type]
     ,[unit_value]
     ,[unit_amount]
     ,[mode_code]
     ,[term]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([term], 4000)) AS [term_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_pol_limit_val]
union all
SELECT 
     [limit_value_id]
     ,[limit_id]
     ,[limit_value]
     ,[value_type]
     ,[mode_type]
     ,[is_allowance]
     ,[unit_type]
     ,[unit_value]
     ,[unit_amount]
     ,[mode_code]
     ,[term]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([term], 4000)) AS [term_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_pol_limit_val]



