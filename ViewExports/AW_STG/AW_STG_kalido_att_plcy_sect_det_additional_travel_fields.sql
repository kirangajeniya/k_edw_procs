
CREATE VIEW [kalido].[att_plcy_sect_det_additional_travel_fields]
AS

SELECT 
	 sd.SECTIONDETAILCODE AS plcy_sect_det_cd 
	,ISNULL(CASE WHEN sd.TRAVEL_TYPE_CD = '' THEN 'Uncoded' ELSE sd.TRAVEL_TYPE_CD END, 'Uncoded') AS cover_type
	,ISNULL(CASE WHEN sd.TRAVEL_CTRY_CD = '' THEN 'Uncoded' ELSE sd.TRAVEL_CTRY_CD END , 'Uncoded') AS furthest_travelling_country
	,ISNULL(CASE WHEN sd.TRAVEL_REGION = '' THEN 'Uncoded' ELSE sd.TRAVEL_REGION END, 'Uncoded') AS travel_region
	,ISNULL(CASE WHEN sd.excess = '' THEN 'Uncoded' ELSE sd.excess end, 'Uncoded') AS excess
	,ISNULL(CASE WHEN sd.TRAVEL_PLANTYPE = '' THEN 'Uncoded' ELSE sd.TRAVEL_PLANTYPE END, 'Uncoded') AS plan_type
	,ISNULL(CASE WHEN sd.TRAVEL_TRVLR_SAME_AS_INSR = '' THEN 'Uncoded' ELSE sd.TRAVEL_TRVLR_SAME_AS_INSR END, 'Uncoded') AS is_policy_holder_travelling
	,sd.SOURCE_KEY AS source_key

FROM 
	EDW_Staging.FGEN.additional_sectiondetail_fields AS sd WITH (NOLOCK)


