--view
CREATE   VIEW ebao.vw_all_claim_t_clm_product_business_class_relation
AS

SELECT 
     [id]
     ,[business_class_code]
     ,[product_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_product_business_class_relation]
union all
SELECT 
     [id]
     ,[business_class_code]
     ,[product_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_product_business_class_relation]



