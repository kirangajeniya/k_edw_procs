--view
CREATE   VIEW ebao.vw_all_claim_t_pty_gender
AS

SELECT 
     [gender_code]
     ,[gender_desc]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_gender]
union all
SELECT 
     [gender_code]
     ,[gender_desc]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_gender]



