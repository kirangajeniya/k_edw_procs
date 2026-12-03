--view
CREATE   VIEW ebao.vw_all_claim_t_clm_payment_type
AS

SELECT 
     [payment_type_code]
     ,[payment_type_name]
     ,[payment_type_desc]
     ,[party_role]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_payment_type]
union all
SELECT 
     [payment_type_code]
     ,[payment_type_name]
     ,[payment_type_desc]
     ,[party_role]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_payment_type]



