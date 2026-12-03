CREATE   VIEW ebao.vw_all_claim_t_clm_party_role
AS

SELECT 
     [role_code]
     ,[role_name]
     ,[region_source]
FROM [AW_SRC].[ebao].[claim_t_clm_party_role]

