--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_field
AS

SELECT 
     [field_id]
     ,[name]
     ,[label_]
     ,[description]
     ,[alias]
     ,[field_type]
     ,[dynamic_fields]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[is_acord]
     ,[acord_path]
     ,[acord_field]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_dd_busi_field]
union all
SELECT 
     [field_id]
     ,[name]
     ,[label_]
     ,[description]
     ,[alias]
     ,[field_type]
     ,[dynamic_fields]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[is_acord]
     ,[acord_path]
     ,[acord_field]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_field]



