--view
CREATE   VIEW ebao.vw_all_claim_t_clm_business_class
AS

SELECT 
     [business_class_code]
     ,[product_code]
     ,[business_class_name]
     ,[business_class_desc]
     ,[ext_business_class_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([business_class_desc], 4000)) AS [business_class_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_business_class]
union all
SELECT 
     [business_class_code]
     ,[product_code]
     ,[business_class_name]
     ,[business_class_desc]
     ,[ext_business_class_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([business_class_desc], 4000)) AS [business_class_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_business_class]


