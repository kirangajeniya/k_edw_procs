--view
CREATE   VIEW ebao.vw_all_claim_t_pty_party_cate
AS

SELECT 
     [party_cate]
     ,[cate_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_party_cate]
UNION ALL
SELECT 
     [party_cate]
     ,[cate_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_party_cate]



