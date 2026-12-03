--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_field_type
AS

SELECT 
     [field_type]
     ,[name]
     ,[description]
     ,[data_type]
     ,[max_length]
     ,[precision]
     ,[java_type]
     ,[min_length]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_field_type]
union all
SELECT 
     [field_type]
     ,[name]
     ,[description]
     ,[data_type]
     ,[max_length]
     ,[precision]
     ,[java_type]
     ,[min_length]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_field_type]



