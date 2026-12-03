
CREATE VIEW [kalido].[att_claim_additional_travel_fields]
AS

SELECT 
	 c.clm_cd
	,c.notifier_name
	,c.notifcation_status
	,c.is_claim_fasttrack
	,c.primary_claim_handler
	,c.is_via_fasttrack
	,c.source_key	
	
FROM 
	EDW_Staging.FGEN.Additional_Claim_Fields AS c WITH (NOLOCK)


