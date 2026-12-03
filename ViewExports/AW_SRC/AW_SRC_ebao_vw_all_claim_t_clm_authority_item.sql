--view
CREATE   VIEW ebao.vw_all_claim_t_clm_authority_item
AS

SELECT 
     [permission_code]
     ,[authority_path]
     ,[code]
     ,[limited_amount]
     ,[assigned_flag]
     ,[assigned_codes]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_authority_item]
union all
SELECT 
     [permission_code]
     ,[authority_path]
     ,[code]
     ,[limited_amount]
     ,[assigned_flag]
     ,[assigned_codes]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_authority_item]


