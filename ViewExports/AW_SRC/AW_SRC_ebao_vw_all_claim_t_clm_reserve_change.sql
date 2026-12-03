--view
CREATE   VIEW ebao.vw_all_claim_t_clm_reserve_change
AS

SELECT 
     [change_id]
     ,[business_id]
     ,[business_level]
     ,[change_type]
     ,[outstanding_changed]
     ,[currency_code]
     ,[close_type]
     ,[reject_reason]
     ,[remark]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_reserve_change]
union all
SELECT 
     [change_id]
     ,[business_id]
     ,[business_level]
     ,[change_type]
     ,[outstanding_changed]
     ,[currency_code]
     ,[close_type]
     ,[reject_reason]
     ,[remark]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_reserve_change]



