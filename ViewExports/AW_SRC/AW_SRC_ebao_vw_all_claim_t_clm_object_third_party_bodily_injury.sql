CREATE   VIEW ebao.vw_all_claim_t_clm_object_third_party_bodily_injury
AS

SELECT 
     [third_party_bodily_injury_id]
     ,[object_id]
     ,[body_part_injured]
     ,[type_of_injury]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_object_third_party_bodily_injury]

