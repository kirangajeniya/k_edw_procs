--view
CREATE   VIEW ebao.vw_all_claim_t_pty_party_decrypt
AS

SELECT 
     [decrypt_id]
     ,[party_id]
     ,[indi_id_number]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([indi_id_number], 4000)) AS [indi_id_number_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_party_decrypt]
UNION ALL
SELECT 
     [decrypt_id]
     ,[party_id]
     ,[indi_id_number]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([indi_id_number], 4000)) AS [indi_id_number_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_party_decrypt]



