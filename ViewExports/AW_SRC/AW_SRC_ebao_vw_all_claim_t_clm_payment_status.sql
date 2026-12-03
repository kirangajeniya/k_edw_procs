--view
CREATE   VIEW ebao.vw_all_claim_t_clm_payment_status
AS

SELECT 
     [payment_status_code]
     ,[payment_status_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_payment_status]
union all
SELECT 
     [payment_status_code]
     ,[payment_status_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_payment_status]



