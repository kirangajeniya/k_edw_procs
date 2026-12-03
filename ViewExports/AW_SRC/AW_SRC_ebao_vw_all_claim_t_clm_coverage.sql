--view
CREATE   VIEW ebao.vw_all_claim_t_clm_coverage
AS

SELECT 
     [coverage_code]
     ,[coverage_name]
     ,[product_code]
     ,[coverage_desc]
     ,[coverage_type_code]
     ,[ext_coverage_code]
     ,[sort_num]
     ,[parent_coverage_code]
     ,[default_coverage_flag]
     ,[available_claiming_flag]
     ,[si_editable_flag]
     ,[limit_id]
     ,[deductible_id]
     ,[use_formula]
     ,[use_calculator]
     ,[ext_coverage_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_coverage]
union all
SELECT 
     [coverage_code]
     ,[coverage_name]
     ,[product_code]
     ,[coverage_desc]
     ,[coverage_type_code]
     ,[ext_coverage_code]
     ,[sort_num]
     ,[parent_coverage_code]
     ,[default_coverage_flag]
     ,[available_claiming_flag]
     ,[si_editable_flag]
     ,[limit_id]
     ,[deductible_id]
     ,[use_formula]
     ,[use_calculator]
     ,[ext_coverage_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_coverage]



