--view
CREATE   VIEW ebao.vw_all_claim_t_clm_claim_type
AS

SELECT 
     [claim_type_code]
     ,[claim_type_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_claim_type]
union all
SELECT 
     [claim_type_code]
     ,[claim_type_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_claim_type]



