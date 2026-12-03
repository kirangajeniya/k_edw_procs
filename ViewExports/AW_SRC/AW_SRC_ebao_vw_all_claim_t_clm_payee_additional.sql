--view
CREATE   VIEW ebao.vw_all_claim_t_clm_payee_additional
AS

SELECT 
     [id]
     ,[settle_payee_id]
     ,[party_id]
     ,[pty_address_id]
     ,[int_address_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[is_secondary_payee]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_payee_additional]
union all
SELECT 
     [id]
     ,[settle_payee_id]
     ,[party_id]
     ,[pty_address_id]
     ,[int_address_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[is_secondary_payee]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_payee_additional]



