
CREATE VIEW [genius_insight].[stage_policy_section_detail]
AS
	
	WITH keyed_section_details as (
		SELECT   		ENMANU , -- Master Number
                        ENMASE , -- Master Sequence
                        ENRKRS , -- Section Sequence
                        ENSDSQ , -- Section Detail Sequence
						external_policy_key,
						external_policy_section_key ,
						CAST(CAST(ENMANU AS VARCHAR(10)) + CAST(ENMASE AS VARCHAR(10)) + CAST(ENRKRS AS VARCHAR(10)) + CAST(ISNULL(ENSDSQ,'') AS VARCHAR(10)) AS BIGINT) as external_key ,
                   		CAST(CAST(ENMANU AS VARCHAR(10)) + CAST(ENMASE AS VARCHAR(10)) + CAST(ENRKRS AS VARCHAR(10)) + CAST(ISNULL(ENSDSQ,'') AS VARCHAR(10)) AS BIGINT) AS policy_section_detail_reference ,
						SPSPWL as written_line_percentage, 
                        SPSPWL as actual_signed_line_percentage,
						SPSPSL as signed_line_percentage, 
                        SPPCOP as broker_order_percentage, 
                        SPSATS as signed_order_percentage, 
                        SPSPES as estimated_signed_line_percentage, 
                        CECVA1 / SPSPSP as section_premium, -- section_premium / Share of Whole % ,
                        SPSPSP , -- share_percentage Share of Whole % (which is Signed Line as a percentage of Signed Order)
                        COEAEA as section_exchange_rate, -- section_exchange_rate ,
                        CECVA1 AS section_premium_100 , -- section_premium_100 , -- this is stored in original currency. The accounting currency is USD.
                        ENA1CD , -- region ,
                        ENA2CD , -- country,
                        ENA3CD , -- state ,
                        ENC4CD , -- geography_code ,
                        d.department_mapping_key ,			
						--gcc.geo_country_key ,		
						cur.currency_mapping_key ,		
						p.PUC_mapping_key ,				
						prd.product_mapping_key ,			
						lob.line_of_business_mapping_key ,	
                        ISNULL(ENEDNO, '000') + ISNULL(COEDNO, '000') AS endorsement_number,
						rsd.source_key,
						ps.policy_key,
						ps.policy_mapping_key,
						ps.policy_section_name,
						ps.policy_section_key,
						ps.policy_section_mapping_key
               FROM     AW_STG.genius_insight.stage_raw_policy_section_details rsd
						LEFT JOIN INSIGHT.mapping.currencies cur ON rsd.COOGCU = cur.currency_code
                                                   AND cur.source_key = rsd.source_key
						LEFT JOIN INSIGHT.mapping.departments d ON rsd.ENC1CD = d.department_code
																  AND d.source_key = rsd.source_key
						LEFT JOIN INSIGHT.mapping.PUCs p ON rsd.ENC3CD = p.PUC_code
														   AND p.source_key = rsd.source_key
						LEFT JOIN INSIGHT.mapping.products prd ON rsd.ENC1CD = prd.product_code
																 AND prd.source_key = rsd.source_key
						LEFT JOIN INSIGHT.mapping.line_of_business lob ON rsd.ENC2CD = lob.line_of_business_code
																		 AND lob.source_key = rsd.source_key
						--LEFT JOIN INSIGHT.mapping.policies pol ON rsd.external_policy_key = pol.external_key
						--										 AND pol.source_key = rsd.source_key
						--										 AND pol.end_day_key is null 
						LEFT JOIN INSIGHT.mapping.policy_sections ps ON rsd.external_policy_section_key = ps.external_key
																		   AND ps.source_key = rsd.source_key
																		   AND ps.end_day_key is null 
						-- LEFT JOIN INSIGHT..geo_country_codes gcc ON gcc.country_name = rsd.country --**CHECK THIS**
			   )

     SELECT  ISNULL(policy_section_detail_key,
                   row_number() OVER ( ORDER BY row_key )) AS policy_section_detail_key ,
            --SectionCode ,
			external_key,
			source_key,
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
			section_exchange_rate ,
            department_mapping_key ,
            geo_location_mapping_key ,
            currency_mapping_key,
            PUC_mapping_key ,
            product_mapping_key ,
            line_of_business_mapping_key ,
            policy_key ,
            policy_mapping_key,
            policy_section_key ,
            policy_section_detail_reference ,
            policy_section_detail_name ,
            policy_section_mapping_key ,
            risk_split_percentage,
            risk_code_mapping_key,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( ISNULL(policy_section_detail_reference,
                                                              'NULL')
                                                              + ISNULL(CAST(signed_line_percentage AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(actual_signed_line_percentage AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(estimated_signed_line_percentage AS VARCHAR(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(risk_code_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(product_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(line_of_business_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(PUC_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(risk_split_percentage AS varchar(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(policy_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(policy_section_mapping_key AS varchar(5)),
                                                              'NULL')                                                              



 ))),
                      3, 32) AS hash_value
					      FROM    ( 
     SELECT				d.policy_section_detail_key ,  
						psd.source_key,                     
                        psd.external_key AS external_key ,
                        psd.external_key AS row_key ,
                        psd.policy_section_name AS policy_section_detail_name ,
                        CAST(psd.external_key AS VARCHAR(50)) AS policy_section_detail_reference ,
                        psd.written_line_percentage ,
                        psd.signed_line_percentage ,
                        psd.actual_signed_line_percentage ,
                        psd.broker_order_percentage ,
                        NULL AS deduction_percentage ,
                        psd.signed_order_percentage ,
                        psd.estimated_signed_line_percentage ,
                        psd.section_premium ,
                        psd.section_premium_100,
                        psd.section_premium AS section_premium_USD ,
                        psd.section_exchange_rate ,
                        psd.department_mapping_key ,
                        NULL AS geo_location_mapping_key,
                        psd.currency_mapping_key ,
                        psd.PUC_mapping_key ,
                        psd.product_mapping_key ,
                        psd.line_of_business_mapping_key ,
                        psd.policy_key ,
                        psd.policy_mapping_key,
                        psd.policy_section_key ,
                        psd.policy_section_name ,
                        psd.policy_section_mapping_key,
                        100.00 AS risk_split_percentage,
                        0 AS risk_code_mapping_key
              FROM      keyed_section_details psd
						LEFT JOIN aw_stg.openbox_insight.etl_exclusions x ON psd.external_policy_key = x.external_key
                                                              AND x.is_policy = 1
                                                              AND x.end_datetime IS NULL
                        LEFT JOIN INSIGHT.mapping.policy_section_details d ON psd.external_key = d.external_key
															  AND d.source_key = psd.source_key 
															  AND d.end_day_key IS NULL 
              WHERE     x.external_key IS NULL
			              ) source_data 
	

