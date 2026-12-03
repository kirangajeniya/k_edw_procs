


CREATE VIEW [openbox_insight].[stage_policy_section_detail]
AS
     SELECT  ISNULL(policy_section_detail_key,
                   row_number() OVER ( ORDER BY row_key )) AS policy_section_detail_key ,
            --SectionCode ,
			external_key,
			CASE WHEN external_key = external_original_section_key
                                 THEN external_key
                                 ELSE external_original_section_key
                            END AS external_original_section_key ,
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
            lRegionKey ,
            lTypeOfGeographicAreaKey ,
            department_mapping_key ,
            geo_location_mapping_key ,
            currency_mapping_key,
            section_status_mapping_key ,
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
															  + ISNULL(CAST(currency_mapping_key AS varchar(20)),
                                                              'NULL')
                                                              + ISNULL(CAST(policy_mapping_key AS varchar(5)),
                                                              'NULL')
                                                              + ISNULL(CAST(policy_section_mapping_key AS varchar(5)),
                                                              'NULL')                                                              



 ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.policy_section_detail_key ,  
						s.source_key,                     
                        psd.external_key AS external_key ,
                        psd.external_key AS row_key ,
						psd.external_original_section_key, 
                        CAST(psd.policy_section_name AS VARCHAR(100)) AS policy_section_detail_name ,
                        CAST(psd.policy_section_reference AS VARCHAR(12)) AS policy_section_detail_reference ,
                        --psd.SectionCode ,
                        psd.written_line_percentage ,
                        psd.signed_line_percentage ,
                        psd.actual_signed_line_percentage ,
                        psd.broker_order_percentage ,
                        psd.deduction_percentage ,
                        psd.signed_order_percentage ,
                        psd.estimated_signed_line_percentage ,
                        psd.section_premium ,
                        psd.section_premium_100 ,
                        psd.section_premium_USD ,
                        psd.section_exchange_rate ,
                        psd.lRegionKey ,
                        psd.lTypeOfGeographicAreaKey ,
                        psd.department_mapping_key ,
                        psd.geo_country_key AS geo_location_mapping_key,
                        psd.currency_mapping_key ,
                        psd.section_status_mapping_key ,
                        psd.PUC_mapping_key ,
                        psd.product_mapping_key ,
                        psd.line_of_business_mapping_key ,
                        psd.policy_key ,
                        psd.policy_mapping_key,
                        psd.policy_section_key ,
                        psd.policy_section_name ,
                        psd.policy_section_mapping_key,
                        psd.risk_split_percentage,
                        ISNULL(psd.risk_code_mapping_key,0) AS risk_code_mapping_key
              FROM      aw_stg.openbox_insight.raw_policy_section_detail psd
                        CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT..sources WHERE source_name = 'openbox') s
						LEFT JOIN aw_stg.openbox_insight.etl_exclusions x ON psd.lPolicyKey = x.external_key
                                                              AND x.is_policy = 1
                                                              AND x.end_datetime IS NULL
                        LEFT JOIN INSIGHT.mapping.policy_section_details d ON psd.external_original_section_key = d.external_original_section_key
																		--AND psd.external_key = d.external_key
																		--AND psd.currency_mapping_key = d.currency_mapping_key
																	AND psd.risk_code_mapping_key = d.risk_code_mapping_key 
                                                              AND d.source_key = s.source_key AND d.end_day_key IS NULL 
              WHERE     x.external_key IS NULL
            ) source_data   
    




