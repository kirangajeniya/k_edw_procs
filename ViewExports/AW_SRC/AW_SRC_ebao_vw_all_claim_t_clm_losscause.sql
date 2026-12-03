--view
CREATE   VIEW ebao.vw_all_claim_t_clm_losscause
AS

SELECT 
     [loss_cause_code]
     ,[loss_cause_name]
     ,[product_line_code]
     ,[loss_cause_desc]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([loss_cause_desc], 4000)) AS [loss_cause_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_losscause]
union all
SELECT 
     [loss_cause_code]
     ,[loss_cause_name]
     ,[product_line_code]
     ,[loss_cause_desc]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([loss_cause_desc], 4000)) AS [loss_cause_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_losscause]



