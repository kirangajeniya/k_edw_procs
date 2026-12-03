
CREATE VIEW [cognos].[stage_claim_additional_travel_fields]
AS

SELECT
	 tc.be_id
	,sc.clm_cd
	,sc.notifier_name
	,sc.notifcation_status
	,sc.is_claim_fasttrack
	,sc.primary_claim_handler	
	,sc.is_via_fasttrack
	,LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
		(				   
			CAST(ISNULL(sc.notifier_name, 0) AS VARCHAR(255))
			+CAST(ISNULL(sc.notifcation_status, 0) AS VARCHAR(255))
			+CAST(ISNULL(sc.is_claim_fasttrack, 0) AS VARCHAR(255))			
			+CAST(ISNULL(sc.primary_claim_handler, 0) AS VARCHAR(255))	
			+CAST(ISNULL(sc.is_via_fasttrack, 0) AS VARCHAR(255)))), 2)) AS hash_value
	,tc.old_be_id
	,sc.source_key

FROM
	
	[AW_STG].[kalido].[att_claim_additional_travel_fields] sc WITH (NOLOCK) INNER JOIN
	[EDW_PREPROD].[cognos].[att_CLM] AS tc WITH (NOLOCK) ON sc.clm_cd = tc.clm_cd AND sc.source_key = tc.source_key AND tc.end_date = '9999-12-31' 
		

