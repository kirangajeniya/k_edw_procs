--view
CREATE   VIEW ebao.vw_all_claim_t_clm_producttype_covertype
AS

SELECT 
     [coverage_type_code]
     ,[product_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[producttype_covertype_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_producttype_covertype]
union all
SELECT 
     [coverage_type_code]
     ,[product_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[producttype_covertype_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_producttype_covertype]



