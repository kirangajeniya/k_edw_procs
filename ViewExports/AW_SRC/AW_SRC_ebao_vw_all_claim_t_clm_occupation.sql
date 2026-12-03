--CCB-12880
CREATE   VIEW ebao.vw_all_claim_t_clm_occupation
AS

SELECT 
	[occupation_id],
	[occupation_code],
	[occupation_desc],
	[is_active_flag],
	[region_source]    
from [AW_SRC].[ebao].[claim_t_clm_occupation]


