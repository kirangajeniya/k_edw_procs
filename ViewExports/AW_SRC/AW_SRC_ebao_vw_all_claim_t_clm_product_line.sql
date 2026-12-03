--view
CREATE   VIEW ebao.vw_all_claim_t_clm_product_line
AS

SELECT 
     [product_line_code]
     ,[product_line_name]
     ,[product_line_desc]
     ,[motor_flag]
     ,[ext_product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_product_line]
union all
SELECT 
     [product_line_code]
     ,[product_line_name]
     ,[product_line_desc]
     ,[motor_flag]
     ,[ext_product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_product_line]



