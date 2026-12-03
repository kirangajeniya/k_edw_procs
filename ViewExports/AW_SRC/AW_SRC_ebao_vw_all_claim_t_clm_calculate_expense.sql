--view
CREATE   VIEW ebao.vw_all_claim_t_clm_calculate_expense
AS

SELECT 
     [cal_expense_id]
     ,[calculate_id]
     ,[item_id]
     ,[reserve_type]
     ,[expense_amount]
     ,[currency_code]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_calculate_expense]
union all
SELECT 
     [cal_expense_id]
     ,[calculate_id]
     ,[item_id]
     ,[reserve_type]
     ,[expense_amount]
     ,[currency_code]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_calculate_expense]


