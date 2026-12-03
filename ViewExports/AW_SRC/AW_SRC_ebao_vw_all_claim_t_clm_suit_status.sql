--view
CREATE   VIEW ebao.vw_all_claim_t_clm_suit_status
AS

SELECT 
     [suit_status_code]
     ,[suit_status_desc]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([suit_status_desc], 4000)) AS [suit_status_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_suit_status]
union all
SELECT 
     [suit_status_code]
     ,[suit_status_desc]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([suit_status_desc], 4000)) AS [suit_status_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_suit_status]



