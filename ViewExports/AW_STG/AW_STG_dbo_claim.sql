
CREATE VIEW [dbo].[claim] AS

/**********************************************************************************
**		Name:	openbox_insight.stage_claim
**		Desc:	Used as the source for the lloyds claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**		04/02/2012		Jeff Devine		Initial version
**      05/28/2012      Jeff Devine     Major refactor to match the policy pattern
**
**		
**********************************************************************************/

SELECT
    claim_key ,
	external_key ,	
	source_key ,
	CAST(NULL AS INT) AS claim_section_key ,
	policy_key ,
	policy_mapping_key ,
	policy_section_key ,
	policy_section_mapping_key ,	
	policy_section_detail_key ,
	policy_section_detail_mapping_key ,	
	0 AS coverage_key ,
	0 AS coverage_mapping_key,
	CAST(claim_reference AS VARCHAR(20)) AS claim_reference , 
	loss_description ,
	UMR ,
	date_of_loss ,
	advised_date ,
	closed_date ,
	last_update_date ,
	assured_mapping_key  ,
	broker_mapping_key ,
	catastrophe_type_mapping_key ,
	claimant_mapping_key ,
	claim_event_mapping_key ,
	claim_handler_mapping_key ,
	loss_area_mapping_key ,
	claim_status_mapping_key ,
	loss_cause_mapping_key ,
	branch_mapping_key , 
	risk_code_mapping_key, 
	hash_value,
	'openbox' AS source_system
FROM
    openbox_insight.stage_claim   
UNION ALL 
SELECT
    claim_key ,
	external_key ,	
	source_key ,
	claim_section_key ,
	policy_key ,
	policy_mapping_key ,
	policy_section_key ,
	policy_section_mapping_key ,	
	0 AS policy_section_detail_key ,
	0 AS policy_section_detail_mapping_key ,	
	0 AS coverage_key ,
	0 AS coverage_mapping_key,
	CAST(claim_reference AS VARCHAR(20)) AS claim_reference ,
	loss_description ,
	NULL AS UMR ,
	date_of_loss ,
	advised_date ,
	closed_date ,
	last_update_date ,
	NULL AS assured_mapping_key  ,
	broker_mapping_key ,
	catastrophe_type_mapping_key ,
	claimant_mapping_key ,
	claim_event_mapping_key ,
	claim_handler_mapping_key ,
	NULL AS loss_area_mapping_key ,
	claim_status_mapping_key ,
	loss_cause_mapping_key ,
	branch_mapping_key , 
	NULL risk_code_mapping_key, 
	hash_value,
	'tirs' AS source_system
FROM
    tirs_insight.stage_claim 



