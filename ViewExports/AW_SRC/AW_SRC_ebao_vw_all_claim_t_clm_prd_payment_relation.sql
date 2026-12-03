--view
CREATE   VIEW ebao.vw_all_claim_t_clm_prd_payment_relation
AS

SELECT 
     [subclaim_type_code]
     ,[coverage_type_code]
     ,[reserve_type_code]
     ,[payment_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[prd_payment_relation_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_prd_payment_relation]
union all
SELECT 
     [subclaim_type_code]
     ,[coverage_type_code]
     ,[reserve_type_code]
     ,[payment_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[prd_payment_relation_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_prd_payment_relation]



