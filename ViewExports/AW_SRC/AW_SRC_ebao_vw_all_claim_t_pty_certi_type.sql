--view
CREATE   VIEW ebao.vw_all_claim_t_pty_certi_type
AS

SELECT 
     [certi_type]
     ,[type_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_certi_type]
union all
SELECT 
     [certi_type]
     ,[type_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_certi_type]



