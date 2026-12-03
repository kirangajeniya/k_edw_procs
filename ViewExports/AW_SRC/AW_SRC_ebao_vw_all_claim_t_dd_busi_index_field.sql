--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_index_field
AS

SELECT 
     [index_field_id]
     ,[index_field_name]
     ,[index_id]
     ,[model_id]
     ,[field_id]
     ,[is_fuzzy]
     ,[is_code_table]
     ,[object_code]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_dd_busi_index_field]
union all
SELECT 
     [index_field_id]
     ,[index_field_name]
     ,[index_id]
     ,[model_id]
     ,[field_id]
     ,[is_fuzzy]
     ,[is_code_table]
     ,[object_code]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_index_field]



