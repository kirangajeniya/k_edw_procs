--view
CREATE   VIEW ebao.vw_all_claim_t_pty_party_type
AS

SELECT 
     [party_type]
     ,[type_name]
     ,[is_org_party]
     ,[description]
     ,[party_cate]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_party_type]
UNION ALL
SELECT 
     [party_type]
     ,[type_name]
     ,[is_org_party]
     ,[description]
     ,[party_cate]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_party_type]



