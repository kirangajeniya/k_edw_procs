--view
CREATE   VIEW ebao.vw_all_claim_t_pty_gdpr_data_access
AS

SELECT 
     [party_id]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[request_by_data_subject]
     ,[restrication_of_processing]
     ,[data_portability_request]
     ,[data_rectification_request]
     ,[right_of_accessrequest]
     ,[right_to_erasure]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_gdpr_data_access]
union all
SELECT 
     [party_id]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[request_by_data_subject]
     ,[restrication_of_processing]
     ,[data_portability_request]
     ,[data_rectification_request]
     ,[right_of_accessrequest]
     ,[right_to_erasure]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_gdpr_data_access]



