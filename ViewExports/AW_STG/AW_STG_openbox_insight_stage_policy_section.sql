
CREATE VIEW [openbox_insight].[stage_policy_section]
AS
WITH    lloyds_keyed_policy_section
              AS ( SELECT   p.policy_key AS policy_key ,
                            p.policy_mapping_key ,
                            lPolicySectionKey AS external_key ,
                            CASE WHEN lPolicySectionKey = lOriginalPolicySectionKey
                                 THEN lPolicySectionKey
                                 ELSE lOriginalPolicySectionKey
                            END AS external_original_section_key ,
                            sSectionDescription AS section_name ,
                            sSectionReference AS section_reference ,
                            CAST (dtPeriodFrom AS DATE) AS section_start_date ,
                            lTypeOfSectionKey AS external_section_type_key ,
                            st.section_status_mapping_key AS policy_section_status_mapping_key ,
							at.applicable_treaty_mapping_key ,
                            ps.source_key
                   FROM     openbox_insight.raw_policy_section ps
                            LEFT JOIN INSIGHT.mapping.policies p ON ps.lPolicyKey = p.external_key
                                                              AND ps.source_key = p.source_key
                                                              AND p.end_day_key IS NULL
                            LEFT JOIN INSIGHT.mapping.section_statuses st ON st.external_key = ps.lEntitystatememberKey
                                                              AND st.source_key = ps.source_key
                            LEFT JOIN aw_stg.openbox_insight.etl_exclusions x ON ps.lPolicyKey = x.external_key
                                                              AND x.is_policy = 1
                                                              AND x.end_datetime IS NULL
							LEFT JOIN INSIGHT.mapping.applicable_treaties at ON at.applicable_treaty_key = ps.lApplicableTreatyKey
                   WHERE    x.external_key IS NULL                
                 )
    SELECT  ISNULL(external_original_section_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_section_key ,
            external_key ,
            policy_section_name ,
            policy_section_reference ,
            external_original_section_key ,
            source_key ,
            policy_key ,
            policy_mapping_key ,
            policy_section_status_mapping_key ,
            policy_section_start_date ,
			applicable_treaty_mapping_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( ISNULL(policy_section_name,
                                                              'NULL')
                                                              + ISNULL(policy_section_reference,
                                                              'NULL')
                                                              + CAST(external_key AS VARCHAR(6))
                                                              + CAST(policy_mapping_key AS VARCHAR(10))
                                                              + CAST(policy_section_status_mapping_key AS VARCHAR(10))
															  + ISNULL(CAST(applicable_treaty_mapping_key AS VARCHAR(10)),'NULL')
                                                              + CAST(policy_section_start_date AS VARCHAR(10)) ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.policy_section_key ,
                        ps.policy_key ,
                        ps.policy_mapping_key ,
                        ps.external_key AS external_key ,
                        ps.external_key AS row_key ,
                        CAST(ps.section_name AS VARCHAR(100)) AS policy_section_name ,
                        CAST(ps.section_reference AS VARCHAR(12)) AS policy_section_reference ,
                        ps.external_original_section_key ,
                        ps.section_start_date AS policy_section_start_date ,
                        ps.policy_section_status_mapping_key ,
						ps.applicable_treaty_mapping_key,
                        ps.source_key
              FROM      lloyds_keyed_policy_section ps
                        LEFT JOIN INSIGHT.mapping.policy_sections d ON ps.external_original_section_key = d.external_original_section_key
																		--AND ps.external_key = d.external_key
                                                              AND d.source_key = ps.source_key
                                                              AND d.end_day_key IS NULL                                                         
            ) source_data



