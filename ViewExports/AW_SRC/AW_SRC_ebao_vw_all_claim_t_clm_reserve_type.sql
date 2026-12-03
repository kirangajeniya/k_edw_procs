--view
CREATE   VIEW ebao.vw_all_claim_t_clm_reserve_type
AS

SELECT 
     [reserve_type_code]
     ,[reserve_type_name]
     ,[reserve_type_desc]
     ,[reserve_sign]
     ,[claim_type_code]
     ,[disable_flag]
     ,[expense_flag]
     ,[sort_num]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([reserve_type_desc], 4000)) AS [reserve_type_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_reserve_type]
union all
SELECT 
     [reserve_type_code]
     ,[reserve_type_name]
     ,[reserve_type_desc]
     ,[reserve_sign]
     ,[claim_type_code]
     ,[disable_flag]
     ,[expense_flag]
     ,[sort_num]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([reserve_type_desc], 4000)) AS [reserve_type_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_reserve_type]



