
CREATE VIEW [dbo].[policy] AS

    /**********************************************************************************
	**		Name:	mapping.policy
	**		Desc:	A view to UNION ALL source system's policy data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's policy data
	**      07/12/2012      Jeff Devine     Added Genius, mostly just a shell for claims
	**
	**		
	**********************************************************************************/


    SELECT  
        policy_key ,
        source_key ,
        external_key ,
        policy_name ,
        policy_reference ,
		business_type_key,
        UMR,
        branch_mapping_key ,
        policy_type_mapping_key  ,
        policy_status_mapping_key ,
        has_renewal,
        underwriting_year,
        inception_date ,
        expiry_date ,
        written_date ,
        bound_date ,
        assured_mapping_key ,
        reassured_mapping_key ,
        broker_mapping_key ,
        policy_form_mapping_key ,
        policy_term_mapping_key ,
        primary_leader_key ,
        secondary_leader_key ,
        underwriter_mapping_key ,
        filcode_2_mapping_key ,
        filcode_4_mapping_key ,
        dtCancel ,
        dtGeneralWarrantyExpiryDate ,
        'openbox' AS source_system,
        hash_value
    FROM    
        openbox_insight.stage_policy (NOLOCK)
/*    
    UNION ALL
    
    SELECT  
        policy_key ,
        source_key ,
        external_key ,
        policy_name ,
        policy_reference ,
		NULL AS business_type_key,
        NULL AS UMR,
        branch_mapping_key  ,
        policy_type_mapping_key  ,
        policy_status_mapping_key  ,
        has_renewal,
        underwriting_year,
        inception_date ,
        expiry_date ,
        written_date ,
        NULL AS bound_date ,
        assured_mapping_key  ,
        NULL AS reassured_key ,
        broker_mapping_key  ,
        NULL AS form_key ,
        NULL AS term_key ,
        NULL AS primary_leader_key ,
        NULL AS secondary_leader_key ,
        underwriter_mapping_key ,
        NULL AS filcode_2_key ,
        NULL AS filcode_4_key ,
        NULL AS dtCancel ,
        dtGeneralWarrantyExpiryDate ,
        'genius' AS source_system,
        hash_value
    FROM    
        [genius_insight].stage_policy (NOLOCK)
    
	UNION ALL 

	    SELECT  
        policy_key ,
        source_key ,
        external_key ,
        policy_name ,
        policy_reference ,
		business_type_key,
        UMR,
        branch_mapping_key  ,
        policy_type_mapping_key  ,
        policy_status_mapping_key ,
        has_renewal,
        underwriting_year,
        inception_date ,
        expiry_date ,
        written_date ,
        bound_date ,
        assured_mapping_key ,
        reassured_mapping_key ,
        broker_mapping_key ,
        policy_form_mapping_key ,
        policy_term_mapping_key ,
        primary_leader_key ,
        secondary_leader_key ,
        underwriter_mapping_key ,
        filcode_2_mapping_key  ,
        filcode_4_mapping_key  ,
        dtCancel ,
        NULL AS dtGeneralWarrantyExpiryDate,
        'tirs' AS source_system,
        hash_value
    FROM    
        tirs_insight.stage_policy (NOLOCK)

*/




