--view
CREATE   VIEW ebao.vw_all_claim_t_pty_branch_status
AS

SELECT 
     [branch_status]
     ,[status_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_branch_status]
union all
SELECT 
     [branch_status]
     ,[status_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_branch_status]



