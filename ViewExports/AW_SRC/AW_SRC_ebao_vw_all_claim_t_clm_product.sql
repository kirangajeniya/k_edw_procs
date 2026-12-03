--view
CREATE   VIEW ebao.vw_all_claim_t_clm_product
AS

SELECT 
     [product_code]
     ,[product_name]
     ,[product_type_code]
     ,[product_desc]
     ,[ext_product_code]
     ,[limit_id]
     ,[deductible_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_product]
union all
SELECT 
     [product_code]
     ,[product_name]
     ,[product_type_code]
     ,[product_desc]
     ,[ext_product_code]
     ,[limit_id]
     ,[deductible_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_product]



