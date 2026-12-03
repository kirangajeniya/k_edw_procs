CREATE   VIEW ebao.vw_all_claim_wica_letter_additional_fields
AS

SELECT 
     [id]
     ,[case_id]
     ,[claim_no]
     ,[letter_template_id]
     ,[field_name]
     ,[field_value]
     ,[type]
     ,[is_selected]
     ,[is_doc_generated]
     ,[updated_by]
     ,[updated_time]
     ,[batch_id]
     ,[batch_status]
     ,[status]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([field_value], 4000)) AS [field_value_trimmed]
from [AW_SRC].[ebao].[claim_wica_letter_additional_fields]

