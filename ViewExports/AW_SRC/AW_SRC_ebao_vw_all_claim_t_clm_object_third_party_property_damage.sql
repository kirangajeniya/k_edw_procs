CREATE   VIEW ebao.vw_all_claim_t_clm_object_third_party_property_damage
AS

SELECT 
     [third_party_property_damage_id]
     ,[object_id]
     ,[heads_of_claim]
     ,[claim_quantification]
     ,[amount_assessed]
     ,[savings]
     ,[amount_settled]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_object_third_party_property_damage]


