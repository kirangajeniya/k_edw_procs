
CREATE VIEW [genius_insight].[stage_policy]
AS
    WITH    genius_keyed_policies
              AS ( SELECT   
			  
							--CAST(CAST(po.MEMANU AS VARCHAR(10))  AS INT) AS external_key ,

							CAST(CAST(po.MEMANU AS VARCHAR(10)) 
                            + CAST(po.MEMASE AS VARCHAR(10)) AS INT) AS external_key ,

                            /*
                            CAST(CAST(po.MEMANU AS VARCHAR(10)) 
                            + CAST(po.MEMASE AS VARCHAR(10)) AS INT) AS external_key , 
							
							removing the endorsement number from the external key as a new endorsement 
							is really just another version of the policy and as such should be given a 
							start and end date
                                                        
                            */
							
							CAST(AW_STG.dbo.century_date_format_to_date(po.MEICDT) AS DATE) AS inception_date ,
                            CAST(AW_STG.dbo.century_date_format_to_date(po.MEEKDT) AS DATE) AS expiry_date ,
                            CAST(AW_STG.dbo.century_date_format_to_date(po.MEMAWD) AS DATE) AS written_date ,
                            
							po.MEUWYR AS underwriting_year ,
                            br.branch_mapping_key ,
                            a.assured_mapping_key ,
                            b.broker_mapping_key ,
                            po.source_key ,
                            po.MEMATI AS policy_name ,
                            po.MEPORF AS policy_reference ,
                            d.department_mapping_key ,
                            pt.policy_type_mapping_key ,
                            ps.policy_status_mapping_key ,
                            CASE po.MEMARW
                              WHEN '' THEN 0
                              ELSE po.MEMARW
                            END AS has_renewal ,
                            uw.underwriter_mapping_key ,
                            po.dtGeneralWarrantyExpiryDate ,
                            ISNULL(po.MEEDNO, '000') AS endorsement_number
                   FROM     AW_STG.genius_insight.raw_policy po
                            LEFT JOIN INSIGHT.mapping.assureds a ON po.MEPNSN = a.assured_code
                                                              AND a.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.branches br ON po.MEMABN = br.branch_code
                                                              AND br.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.brokers b ON po.MEBRNC = b.broker_code
                                                              AND b.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.departments d ON po.MEMAC1 = d.department_code
                                                              AND d.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.products p ON po.MEPRCO = p.product_code
                                                              AND p.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.policy_types pt ON po.MEMJCD = pt.policy_type_code
                                                              AND pt.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.policy_statuses ps ON po.MESSCD = ps.status_code
                                                              AND ps.source_key = po.source_key
                            LEFT JOIN INSIGHT.mapping.underwriters uw ON po.MEDPCD = uw.underwriter_code
                                                              AND uw.source_key = po.source_key
                 )
    SELECT  ISNULL(policy_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_key ,
            source_key ,
            external_key ,
            CAST(policy_name AS VARCHAR(30)) AS policy_name ,
            CAST(policy_reference AS VARCHAR(15)) AS policy_reference ,
            department_mapping_key ,
            branch_mapping_key ,
            policy_type_mapping_key ,
            policy_status_mapping_key ,
            has_renewal ,
            underwriting_year ,
            inception_date ,
            expiry_date ,
            written_date ,
            assured_mapping_key ,
            broker_mapping_key ,
            underwriter_mapping_key ,
            dtGeneralWarrantyExpiryDate ,
            endorsement_number ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( 
                                                              ISNULL(CAST(endorsement_number AS VARCHAR(10)),
                                                              'NULL') ))), 3, 32) AS hash_value
    FROM    ( SELECT    po.policy_key ,
                        ps.external_key AS external_key ,
                        ps.external_key AS row_key ,
                        ps.policy_name ,
                        ps.policy_reference ,
                        ps.source_key ,
                        ps.inception_date ,
                        ps.expiry_date ,
                        ps.written_date ,
                        ps.underwriting_year ,
                        ps.branch_mapping_key ,
                        ps.assured_mapping_key ,
                        ps.broker_mapping_key ,
                        ps.department_mapping_key ,
                        ps.policy_type_mapping_key ,
                        ps.policy_status_mapping_key ,
                        ps.has_renewal ,
                        ps.underwriter_mapping_key ,
                        ps.dtGeneralWarrantyExpiryDate ,
                        ps.endorsement_number
              FROM      genius_keyed_policies ps
                        LEFT JOIN INSIGHT.mapping.policies po ON po.external_key = ps.external_key
                                                              AND po.source_key = ps.source_key
                                                              AND po.end_day_key IS NULL
            ) source_data



