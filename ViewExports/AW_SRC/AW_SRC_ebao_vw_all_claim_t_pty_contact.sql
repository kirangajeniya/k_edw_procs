--view
CREATE   VIEW ebao.vw_all_claim_t_pty_contact
AS

SELECT 
     [contact_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_tel]
     ,[email]
     ,[fax]
     ,[hand_phone]
     ,[home_tel]
     ,[party_id]
     ,[business_object_id]
     ,[is_primary_contact]
     ,[contact_status]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_contact]
union all
SELECT 
     [contact_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_tel]
     ,[email]
     ,[fax]
     ,[hand_phone]
     ,[home_tel]
     ,[party_id]
     ,[business_object_id]
     ,[is_primary_contact]
     ,[contact_status]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_contact]



