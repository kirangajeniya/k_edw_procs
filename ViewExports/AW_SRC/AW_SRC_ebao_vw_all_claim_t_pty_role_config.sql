--view
CREATE   VIEW ebao.vw_all_claim_t_pty_role_config
AS

SELECT 
     [role_type]
     ,[role_name]
     ,[create_date]
     ,[is_org]
     ,[status]
     ,[external_code]
     ,[dm_mapping_ext_code]
     ,[is_ven]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_role_config]
UNION ALL
SELECT 
     [role_type]
     ,[role_name]
     ,[create_date]
     ,[is_org]
     ,[status]
     ,[external_code]
     ,[dm_mapping_ext_code]
     ,[is_ven]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_role_config]



