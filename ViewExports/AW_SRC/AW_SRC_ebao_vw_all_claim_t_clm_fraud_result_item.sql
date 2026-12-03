--view
CREATE   VIEW ebao.vw_all_claim_t_clm_fraud_result_item
AS

SELECT 
     [item_id]
     ,[object_id]
     ,[subject_code]
     ,[question_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_fraud_result_item]
union all
SELECT 
     [item_id]
     ,[object_id]
     ,[subject_code]
     ,[question_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_fraud_result_item]



