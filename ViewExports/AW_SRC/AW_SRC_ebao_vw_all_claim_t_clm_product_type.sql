--view
CREATE   VIEW ebao.vw_all_claim_t_clm_product_type
AS

SELECT 
     [product_type_code]
     ,[product_type_name]
     ,[product_line_code]
     ,[product_type_desc]
     ,[ext_product_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[product_type_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_product_type]
union all
SELECT 
     [product_type_code]
     ,[product_type_name]
     ,[product_line_code]
     ,[product_type_desc]
     ,[ext_product_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[product_type_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_product_type]



