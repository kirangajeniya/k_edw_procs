--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_object_relation
AS

SELECT 
     [relation_id]
     ,[object_id]
     ,[parent_object_id]
     ,[relation_type]
     ,[is_auto_generate_child]
     ,[dynamic_fields]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[min_occurrence]
     ,[max_occurrence]
     ,[max_occurrence_expression]
     ,[min_occurrence_expression]
     ,[model_relation_name]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([max_occurrence_expression], 4000)) AS [max_occurrence_expression_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([min_occurrence_expression], 4000)) AS [min_occurrence_expression_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_object_relation]
union all
SELECT 
     [relation_id]
     ,[object_id]
     ,[parent_object_id]
     ,[relation_type]
     ,[is_auto_generate_child]
     ,[dynamic_fields]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[min_occurrence]
     ,[max_occurrence]
     ,[max_occurrence_expression]
     ,[min_occurrence_expression]
     ,[model_relation_name]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([max_occurrence_expression], 4000)) AS [max_occurrence_expression_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([min_occurrence_expression], 4000)) AS [min_occurrence_expression_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_object_relation]



