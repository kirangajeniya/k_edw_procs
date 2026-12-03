--view
CREATE   VIEW ebao.vw_all_claim_t_pty_industry_category
AS

SELECT 
     [industry_category]
     ,[industry_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_industry_category]
union all
SELECT 
     [industry_category]
     ,[industry_name]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_industry_category]



