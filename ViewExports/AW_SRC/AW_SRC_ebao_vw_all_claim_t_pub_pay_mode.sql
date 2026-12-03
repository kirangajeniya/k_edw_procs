--view
CREATE   VIEW ebao.vw_all_claim_t_pub_pay_mode
AS

SELECT 
     [pay_mode_id]
     ,[pay_mode_name]
     ,[is_collection]
     ,[is_payment]
     ,[status]
     ,[pay_mode_code]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pub_pay_mode]
UNION ALL
SELECT 
     [pay_mode_id]
     ,[pay_mode_name]
     ,[is_collection]
     ,[is_payment]
     ,[status]
     ,[pay_mode_code]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pub_pay_mode]



