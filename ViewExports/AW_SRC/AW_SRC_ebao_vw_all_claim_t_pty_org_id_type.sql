--view
CREATE   VIEW ebao.vw_all_claim_t_pty_org_id_type
AS

SELECT 
     [org_id_type]
     ,[type_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_org_id_type]
UNION ALL
SELECT 
     [org_id_type]
     ,[type_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_org_id_type]



