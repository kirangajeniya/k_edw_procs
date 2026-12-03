--view
CREATE   VIEW ebao.vw_all_claim_t_clm_accident
AS

SELECT 
     [accident_code]
     ,[accident_name]
     ,[accident_desc]
     ,[start_date]
     ,[expiry_date]
     ,[valid_flag]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[from_date]
     ,[to_date]
     ,[area]
     ,[loss_code]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([accident_desc], 4000)) AS [accident_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_accident]
union all
SELECT 
     [accident_code]
     ,[accident_name]
     ,[accident_desc]
     ,[start_date]
     ,[expiry_date]
     ,[valid_flag]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[from_date]
     ,[to_date]
     ,[area]
     ,[loss_code]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([accident_desc], 4000)) AS [accident_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_accident]



