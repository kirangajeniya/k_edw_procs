--view
CREATE   VIEW ebao.vw_all_claim_t_clm_authority_def
AS

SELECT 
     [code]
     ,[name]
     ,[leaf_type]
     ,[data_type]
     ,[code_table]
     ,[parent_code]
     ,[disable_flag]
     ,[order_num]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_authority_def]
union all
SELECT 
     [code]
     ,[name]
     ,[leaf_type]
     ,[data_type]
     ,[code_table]
     ,[parent_code]
     ,[disable_flag]
     ,[order_num]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_authority_def]



