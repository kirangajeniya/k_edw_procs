
CREATE VIEW [dbo].[policy_section_detail]
AS
    /**********************************************************************************
	**		Name:	dbo.policy_section_detail
	**		Desc:	A view to UNION ALL source system's policy_section_detail data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's policy_section_detail data
	**
	**		
	**********************************************************************************/

SELECT  policy_section_detail_key,
        external_key ,
		external_original_section_key,
        written_line_percentage ,
        signed_line_percentage ,
        actual_signed_line_percentage ,
        broker_order_percentage ,
        deduction_percentage ,
        signed_order_percentage ,
        estimated_signed_line_percentage ,
        section_premium ,
        section_premium_100 ,
        section_premium_USD ,
        section_exchange_rate AS section_premium_exchange_rate ,
        lRegionKey ,
        lTypeOfGeographicAreaKey ,
        department_mapping_key ,
        geo_location_mapping_key ,
        currency_mapping_key ,
        PUC_mapping_key ,
        product_mapping_key ,
        line_of_business_mapping_key ,
        policy_key ,
		policy_mapping_key,
        policy_section_key ,
        policy_section_detail_reference ,
        policy_section_detail_name ,
        policy_section_mapping_key ,
        ISNULL(risk_split_percentage,100.00) AS risk_split_percentage,
        risk_code_mapping_key as risk_code_mapping_key,        
        hash_value,
        'openbox' AS source_system,
        source_key
FROM    openbox_insight.stage_policy_section_detail (NOLOCK)

UNION ALL 

SELECT  policy_section_detail_key,
        external_key ,
		NULL AS external_original_section_key,
        written_line_percentage ,
        signed_line_percentage ,
        actual_signed_line_percentage ,
        broker_order_percentage ,
        deduction_percentage ,
        signed_order_percentage ,
        estimated_signed_line_percentage ,
        section_premium ,
        section_premium_100 ,
        section_premium_USD ,
        section_exchange_rate AS section_premium_exchange_rate ,
        NULL AS lRegionKey ,
        NULL AS lTypeOfGeographicAreaKey ,
        department_mapping_key ,
        NULL AS geo_location_mapping_key ,
        currency_mapping_key ,
        PUC_mapping_key ,
        product_mapping_key ,
        line_of_business_mapping_key ,
        policy_key ,
		policy_mapping_key,
        policy_section_key ,
        policy_section_detail_reference ,
        policy_section_detail_name ,
        policy_section_mapping_key ,
        100.00 AS risk_split_percentage,
        NULL AS risk_code_mapping_key,
        hash_value,
        'GENIUS' AS source_system,
        source_key
FROM    [genius_insight].stage_policy_section_detail (NOLOCK)
    




