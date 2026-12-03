--view
CREATE   VIEW ebao.vw_all_claim_t_pty_courtesy_title
AS

SELECT 
     [courtesy_title]
     ,[title_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pty_courtesy_title]
union all
SELECT 
     [courtesy_title]
     ,[title_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pty_courtesy_title]



