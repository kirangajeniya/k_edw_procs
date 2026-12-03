--view
CREATE   VIEW ebao.vw_all_claim_t_clm_subclaim_type
AS

SELECT 
     [subclaim_type_code]
     ,[product_line_code]
     ,[subclaim_type_name]
     ,[is_unique]
     ,[is_insured_object]
     ,[subclaim_type_desc]
     ,[fraud_subject_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([subclaim_type_desc], 4000)) AS [subclaim_type_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_subclaim_type]
union all
SELECT 
     [subclaim_type_code]
     ,[product_line_code]
     ,[subclaim_type_name]
     ,[is_unique]
     ,[is_insured_object]
     ,[subclaim_type_desc]
     ,[fraud_subject_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([subclaim_type_desc], 4000)) AS [subclaim_type_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_subclaim_type]



