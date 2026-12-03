----CCB-12880
CREATE   VIEW ebao.vw_all_claim_t_clm_injury_wica
AS

SELECT
	[wica_injury_id],
	[wica_object_id],
	[injury_type],
	[injury_other],
	[injury_body_parts],
	[business_object_id],
	[dynamic_fields],
	[insert_by],
	[insert_time],
	[update_by],
	[update_time],
	[injury_mom_id],
	[region_source],
	CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
From [AW_SRC].[ebao].[claim_t_clm_injury_wica]


