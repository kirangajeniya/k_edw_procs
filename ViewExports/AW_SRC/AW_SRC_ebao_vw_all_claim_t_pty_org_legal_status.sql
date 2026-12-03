--view
CREATE   VIEW ebao.vw_all_claim_t_pty_org_legal_status
AS

SELECT 
     [legal_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_org_legal_status]
UNION ALL
SELECT 
     [legal_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_org_legal_status]



