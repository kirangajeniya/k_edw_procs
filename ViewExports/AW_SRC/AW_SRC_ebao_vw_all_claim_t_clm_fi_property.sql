--view
CREATE   VIEW ebao.vw_all_claim_t_clm_fi_property
AS

SELECT 
     [fi_id]
     ,[property_name]
     ,[owner_name]
     ,[claimant_is_owner]
     ,[address]
     ,[contact_tel]
     ,[property_remark]
     ,[lossitem_remark]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([property_name], 4000)) AS [property_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([owner_name], 4000)) AS [owner_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([address], 4000)) AS [address_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([property_remark], 4000)) AS [property_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([lossitem_remark], 4000)) AS [lossitem_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_fi_property]
union all
SELECT 
     [fi_id]
     ,[property_name]
     ,[owner_name]
     ,[claimant_is_owner]
     ,[address]
     ,[contact_tel]
     ,[property_remark]
     ,[lossitem_remark]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([property_name], 4000)) AS [property_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([owner_name], 4000)) AS [owner_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([address], 4000)) AS [address_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([property_remark], 4000)) AS [property_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([lossitem_remark], 4000)) AS [lossitem_remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_fi_property]



