--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_java_property
AS

SELECT 
     [property_id]
     ,[name]
     ,[description]
     ,[class_id]
     ,[java_type]
     ,[alias]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[table_name]
     ,[column_name]
     ,[business_key]
     ,[field_length]
     ,[field_precision]
     ,[field_scale]
     ,[field_comments]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([field_comments], 4000)) AS [field_comments_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_java_property]
union all
SELECT 
     [property_id]
     ,[name]
     ,[description]
     ,[class_id]
     ,[java_type]
     ,[alias]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[table_name]
     ,[column_name]
     ,[business_key]
     ,[field_length]
     ,[field_precision]
     ,[field_scale]
     ,[field_comments]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([field_comments], 4000)) AS [field_comments_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_java_property]



