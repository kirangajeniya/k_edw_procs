--view
CREATE   VIEW ebao.vw_all_claim_t_clm_coverage_type
AS

SELECT 
     [coverage_type_code]
     ,[coverage_type_name]
     ,[product_line_code]
     ,[coverage_type_desc]
     ,[ext_coverage_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([coverage_type_desc], 4000)) AS [coverage_type_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_coverage_type]
union all
SELECT 
     [coverage_type_code]
     ,[coverage_type_name]
     ,[product_line_code]
     ,[coverage_type_desc]
     ,[ext_coverage_type_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([coverage_type_desc], 4000)) AS [coverage_type_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_coverage_type]



