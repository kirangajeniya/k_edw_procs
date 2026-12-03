--view
CREATE   VIEW ebao.vw_all_claim_t_clm_suit_type
AS

SELECT 
     [suit_type_code]
     ,[suit_type_desc]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([suit_type_desc], 4000)) AS [suit_type_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_suit_type]
union all
SELECT 
     [suit_type_code]
     ,[suit_type_desc]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([suit_type_desc], 4000)) AS [suit_type_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_suit_type]



