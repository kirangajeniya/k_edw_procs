
CREATE VIEW [cognos].[stage_att_plcy_sect_det_additional_travel_fields]
AS


SELECT
	 sd.be_id
	,s.plcy_sect_det_cd
	,s.cover_type
	,s.furthest_travelling_country
	,s.travel_region
	,s.excess
	,s.plan_type
	,s.is_policy_holder_travelling
	,LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
		(				   
			CAST(ISNULL(s.cover_type, 0) AS VARCHAR(255))
			+CAST(ISNULL(s.furthest_travelling_country, 0) AS VARCHAR(255))
			+CAST(ISNULL(s.travel_region, 0) AS VARCHAR(255))
			+CAST(ISNULL(s.excess, 0) AS VARCHAR(255))
			+CAST(ISNULL(s.plan_type, 0) AS VARCHAR(255))
			+CAST(ISNULL(s.is_policy_holder_travelling, 0) AS VARCHAR(255)))), 2)) AS hash_value
	,sd.old_be_id
	,s.source_key

FROM
	
	[AW_STG].[kalido].[att_plcy_sect_det_additional_travel_fields] s WITH (NOLOCK) INNER JOIN
	[EDW_PREPROD].[cognos].[att_PLCY_SECT_DET] AS sd WITH (NOLOCK) ON s.plcy_sect_det_cd  = sd.plcy_sect_det_cd AND s.source_key = sd.source_key AND sd.end_date = '9999-12-31' 
		

