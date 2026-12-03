--view
CREATE   VIEW ebao.vw_all_claim_t_pty_contact_status
AS

SELECT 
     [contact_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_contact_status]
union all
SELECT 
     [contact_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_contact_status]



