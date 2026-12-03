
CREATE VIEW [openbox_insight].[raw_policy_section_detail]
AS 

    /**********************************************************************************
	**		Name:	dbo.policy_section_detail
	**		Desc:	Used as the source for the lloyds policy etl.
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		18/08/2011		Neil Reilly		A view to present the lloyds policy policy 
	**										data as it appears in the source tables.
	**		
	**********************************************************************************/


WITH    keyed_policy_section_detail
          AS ( SELECT   PS.lPolicyFolderKey ,
                        PS.lPolicyKey ,
                        PS.lPolicySectionKey ,
                        PS.lPolicyActivityKey ,
						external_original_section_key = ps.lOriginalPolicySectionKey ,
                        SectionDetailCode = PS.lOriginalPolicySectionKey ,
                        section_name = PS.sSectionDescription ,
                        PS.lTypeOfReportingLayerKey ,
                        PS.lPSLimitCcyKey ,
                        PS.lOriginalPolicySectionKey ,
                        section_premium = ( dTotalRatedPremium
                                            * dWrittenLinePC ) / 100 ,
                        section_premium_100 = dTotalRatedPremium ,
                        section_premium_USD = ( dTotalRatedPremium
                                                * dWrittenLinePC )
                        / ( PS.dSectionPremiumROE * 100 ) ,
                        section_exchange_rate = dSectionPremiumROE ,
                        SectionStatus = S.external_status_key ,
                        sSectionReference = PS.sSectionReference ,
                        PS.lRegionKey ,
                        PS.lTypeOfGeographicAreaKey ,
                        PS.lStateKey ,
                        PS.lSubdivisionKey ,
                        PS.lTypeOfSectionKey ,
                        PS.lTypeOfOccupancyKey ,
                        PS.ncountrycodekey ,
                        s.external_section_key ,
                        ps.dWrittenLinePC AS written_line_percentage ,
                        PS.dActualSignedLinePC AS signed_line_percentage ,
                        PS.dBrokersOrderPC AS broker_order_percentage ,
                        ps.dActualSignedLinePC AS actual_signed_line_percentage ,
                        ps.dDeductionsPC AS deduction_percentage ,
                        ps.dSignedOrderPC AS signed_order_percentage ,
                        ps.dActualEstimatedLinePC AS estimated_signed_line_percentage ,
                        s.source_key ,
                        s.lTypeofRiskCodeKey ,
                        s.dsplitpc AS risk_split_percentage --,
                        --ps.risk_rank
               FROM     AW_SRC.openbox_insight.PolicySection PS
                        INNER JOIN AW_STG.openbox_insight.stage_raw_policies P ON PS.lPolicyActivityKey = P.lPolicyActivityKey
                        LEFT JOIN AW_STG.openbox_insight.stage_raw_policy_sections s ON s.external_section_key = PS.lPolicySectionKey
						--where ps.lpolicysectionkey = 9551
             )
    SELECT  --ps.SectionCode ,
            ps.lPolicySectionKey AS external_key ,
			ps.lOriginalPolicySectionKey AS external_original_section_key,
            --ps.SectionDetailCode AS external_key,
            written_line_percentage ,
            signed_line_percentage ,
            actual_signed_line_percentage ,
            broker_order_percentage ,
            deduction_percentage ,
            signed_order_percentage ,
            estimated_signed_line_percentage ,
            ps.section_premium ,
            ps.section_premium_100 ,
            ps.section_premium_USD ,
            ps.section_exchange_Rate ,
            ps.lRegionKey ,
            ps.lTypeOfGeographicAreaKey ,
            d.department_mapping_key ,
            gcc.geo_country_key ,
            c.currency_mapping_key ,
            ss.section_status_mapping_key ,
            puc.PUC_mapping_key ,
            prd.product_mapping_key ,
            lob.line_of_business_mapping_key ,
            ps2.policy_key ,
            ps2.policy_section_key ,
            ps2.policy_section_reference ,
            ps2.policy_section_name ,
            ps2.policy_section_mapping_key ,
            ps2.policy_mapping_key ,
            --ps.lTypeofRiskCodeKey ,
            rc.risk_code_mapping_key ,
            ps.risk_split_percentage ,
            --ps.risk_rank ,
            lPolicyKey
    FROM    keyed_policy_section_detail ps
            LEFT JOIN INSIGHT.mapping.currencies c ON ps.lPSLimitCcyKey = c.external_key
                                                     AND c.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.section_statuses ss ON ps.SectionStatus = ss.external_key
                                                            AND ss.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.PUCs PUC ON ps.lTypeOfOccupancyKey = PUC.external_key
                                                 AND puc.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.departments d ON ps.lSubdivisionKey = d.external_key
                                                      AND d.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.products prd ON ps.lTypeOfReportingLayerKey = prd.external_key
                                                     AND prd.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.geo_locations loc_c ON PS.ncountrycodekey = loc_c.external_key
                                                            AND loc_c.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.geo_locations loc_s ON PS.lStateKey = loc_s.external_key
                                                            AND loc_s.source_key = ps.source_key
            LEFT JOIN INSIGHT.mdm.geo_country_codes gcc ON ISNULL(loc_s.geo_country_key,
                                                              loc_c.geo_country_key) = gcc.geo_country_key
            LEFT JOIN INSIGHT.mapping.line_of_business lob ON ps.lTypeOfSectionKey = lob.external_key
                                                             AND lob.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.policy_sections ps2 ON ps.external_section_key = ps2.external_key
                                                            AND ps2.source_key = ps.source_key
            LEFT JOIN INSIGHT.mapping.risk_codes rc ON ps.lTypeofRiskCodeKey = rc.external_key
                                                      AND ps2.source_key = ps.source_key
    WHERE   ps2.end_day_key IS NULL;
	


