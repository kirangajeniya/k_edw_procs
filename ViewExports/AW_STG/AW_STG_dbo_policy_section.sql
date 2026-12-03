
CREATE VIEW [dbo].[policy_section]
AS
    /**********************************************************************************
	**		Name:	dbo.policy_section
	**		Desc:	A view to UNION ALL source system's policy_section data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's policy_section data
	**
	**		
	**********************************************************************************/

SELECT  policy_section_key ,
        external_key ,
        policy_section_name ,
        policy_section_reference ,
		external_original_section_key,
        source_key ,
        policy_key ,
        policy_mapping_key,
        policy_section_status_mapping_key AS section_status_mapping_key ,
		applicable_treaty_mapping_key ,
        policy_section_start_date ,
        'openbox' AS source_system,
        hash_value
FROM    AW_STG.openbox_insight.stage_policy_section (NOLOCK)


