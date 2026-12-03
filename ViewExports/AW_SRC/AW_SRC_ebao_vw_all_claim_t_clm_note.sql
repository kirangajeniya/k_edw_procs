--view
CREATE   VIEW ebao.vw_all_claim_t_clm_note
AS

SELECT 
     [note_id]
     ,[case_id]
     ,[object_id]
     ,[note_subject]
     ,[note_content]
     ,[note_category]
     ,[send_message_to]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[note_level]
     ,[note_user_type]
     ,[note_overview]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([note_subject], 4000)) AS [note_subject_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([note_content], 4000)) AS [note_content_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_note]
union all
SELECT 
     [note_id]
     ,[case_id]
     ,[object_id]
     ,[note_subject]
     ,[note_content]
     ,[note_category]
     ,[send_message_to]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[note_level]
     ,[note_user_type]
     ,[note_overview]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([note_subject], 4000)) AS [note_subject_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([note_content], 4000)) AS [note_content_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_note]



