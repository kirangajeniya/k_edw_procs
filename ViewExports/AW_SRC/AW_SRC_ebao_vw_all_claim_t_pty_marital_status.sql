--view
CREATE   VIEW ebao.vw_all_claim_t_pty_marital_status
AS

SELECT 
     [marital_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_marital_status]
union all
SELECT 
     [marital_status]
     ,[status_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_marital_status]



