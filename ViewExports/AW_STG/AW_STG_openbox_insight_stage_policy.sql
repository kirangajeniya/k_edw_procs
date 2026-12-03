
CREATE VIEW [openbox_insight].[stage_policy]
AS
    /**********************************************************************************
	**		Name:	dbo.policy
	**		Desc:	A view to union all source system's policy data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's policies data
	**		07/12/2016		Kevin Broderick	Adding logic to update branch code to LLYSING for P09720L pols
	**		14/12/2016		Kevin Broderick	Forcing repromote for rebuild
	**		21/07/2026		Robert Mc Gonigle	Intercept records where we see a policy status of 2254
	**                                          (a rare cancellation code) and save them as 2204 (the 
	**                                          cancellation code used by all other records.
	**                                          DENG-509, CHG0033145
	**		
	**********************************************************************************/

    WITH    lloyds_keyed_policies
              AS ( SELECT   lp.lPolicyKey AS external_policy_key ,
                            lp.lPolicyActivityKey AS policy_activity_key ,
                            lp.sName AS policy_name ,
                            lp.sPolicyReference AS policy_reference ,
                            lp.sUMR AS UMR ,
                            CASE WHEN llysingpols.sPolicyReference IS NOT NULL
                                 THEN llysingpols.branch_mapping_key
                                 ELSE brn.branch_mapping_key
                            END AS branch_mapping_key ,							
                            pt.policy_type_mapping_key ,
                            ps.policy_status_mapping_key ,
                            CAST(lp.dtPeriodFrom AS DATE) AS inception_date ,
                            CAST(lp.dtPeriodTo AS DATE) AS expiry_date ,
                            CAST(lp.dt1stWritten AS DATE) AS written_date ,
                            CAST(lp.dtWrittenDate AS DATE) AS bound_date ,
                            lp.nYearOfAccount AS underwriting_year ,
                            lp.bRenewalCreated AS has_renewal ,
                            a.assured_mapping_key ,
                            r.assured_mapping_key AS reassured_mapping_key ,
                            brk.broker_mapping_key ,
                            f.policy_form_mapping_key ,
                            t.policy_term_mapping_key ,
                            u.underwriter_mapping_key ,
                            lLeaderContactKey AS primary_leader_key ,
                            lLeader2ContactKey AS secondary_leader_key ,
                            f2.filcode_2_mapping_key ,
                            f4.filcode_4_mapping_key ,
                            c.iso_currency_key AS policy_iso_currency_key ,
                            CASE WHEN lp.lTypeOfProductGroupKey <> 3 THEN 2
                                 ELSE 1
                            END AS business_type_key ,
                            lp.source_key ,
                            CAST (lp.dtGeneralWarrantyExpiryDate AS DATE) AS dtGeneralWarrantyExpiryDate ,
                            lp.dtCancel
                   FROM     AW_STG.openbox_insight.raw_policy lp
                            LEFT JOIN Insight.mapping.PUCs pucs ON lp.lTypeOfOccupancyKey = pucs.external_key
                                                              AND lp.source_key = pucs.source_key
                            LEFT JOIN Insight.mapping.departments d ON lp.lActivitySubdivisionKey = d.external_key
                                                              AND lp.source_key = d.source_key
                            LEFT JOIN Insight.mapping.branches brn ON lp.lTypeOfOffice = brn.external_key
                                                              AND lp.source_key = brn.source_key
                            LEFT JOIN Insight.mapping.products prd ON lp.lTypeOfReportingLayerKey = prd.external_key
                                                              AND lp.source_key = prd.source_key
                            LEFT JOIN Insight.mapping.policy_types pt ON lp.ltypeOfClientMOPKey = pt.external_key
                                                              AND lp.source_key = pt.source_key
                            LEFT JOIN Insight.mapping.policy_statuses ps ON
							  --DENG-509
							  --21/07/2026 RMG Intercept records where we see a policy status of 2254 (a rare cancellation code)
							  --and save them as 2204 (the cancellation code used by all other records.
							  CASE WHEN lp.lEntitystatememberKey = 2254 THEN 2204 ELSE lp.lEntitystatememberKey END = ps.external_key
                                                              AND lp.source_key = ps.source_key
                            LEFT JOIN Insight.mapping.assureds a ON lp.lOriginalInsuredContactKey = a.external_key
                                                              AND lp.source_key = a.source_key
                            LEFT JOIN Insight.mapping.assureds r ON lp.lReassuredContactKey = r.external_key
                                                              AND lp.source_key = r.source_key
                            LEFT JOIN Insight.mapping.brokers brk ON lp.lBrokerContactKey = brk.external_key
                                                              AND lp.source_key = brk.source_key
															  AND brk.modify_datetime IS NULL
                            LEFT JOIN Insight.mapping.policy_forms f ON lp.lPSTypeOfPeriodKey = f.external_key
                                                              AND lp.source_key = f.source_key
                            LEFT JOIN Insight.mapping.policy_terms t ON DATEDIFF(MONTH,
                                                              lp.dtPeriodFrom,
                                                              lp.dtPeriodTo) = t.policy_term_key
                                                              AND lp.source_key = t.source_key
                            LEFT JOIN Insight.mapping.underwriters u ON lp.lUnderwriterContactKey = u.external_key
                                                              AND lp.source_key = u.source_key
                            --LEFT JOIN INSIGHT.mapping.currencies c ON lp.external_limit_currency_key = c.external_key
                            LEFT JOIN Insight.mapping.currencies c ON lp.lPolicyCurrencyKey = c.external_key
                                                              AND lp.source_key = c.source_key
                            LEFT JOIN Insight.mapping.filcodes_2 f2 ON lp.lTypeOfFILCode2Key = f2.external_key
                                                              AND lp.source_key = f2.source_key
                            LEFT JOIN Insight.mapping.filcodes_4 f4 ON lp.lTypeOfFILCode4Key = f4.external_key
                                                              AND lp.source_key = f4.source_key
                            LEFT JOIN AW_STG.openbox_insight.etl_exclusions x ON lp.lPolicyKey = x.external_key
                                                              AND x.is_policy = 1
                                                              AND x.end_datetime IS NULL
                            LEFT JOIN AW_STG.openbox_insight.stage_policy_llysing llysingpols ON llysingpols.sPolicyReference = lp.sPolicyReference
                   WHERE    x.external_key IS NULL --AND nYearOfAccount >= DATEPART(YEAR,(DATEADD(YEAR,-2,GETDATE())))				 
																	                      
                            
                 )
    SELECT  ISNULL(policy_key, ROW_NUMBER () OVER ( ORDER BY row_key )) AS policy_key ,
            source_key ,
            external_key ,
            policy_name ,
            policy_reference ,
            UMR ,
			business_type_key,
            branch_mapping_key  ,
            policy_type_mapping_key ,
            policy_status_mapping_key,
            inception_date ,
            expiry_date ,
            written_date ,
            bound_date ,
            underwriting_year ,
            has_renewal ,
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
            dtGeneralWarrantyExpiryDate ,
            dtCancel ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( CAST(ISNULL(source_key,
                                                              0) AS VARCHAR(10))
															  + CAST(ISNULL(policy_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(external_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_name,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_reference,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(UMR,
                                                              0) AS VARCHAR(17))
                                                              + CAST(ISNULL(branch_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_type_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_status_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(inception_date,
                                                              '1900-01-01') AS VARCHAR(10))
                                                              + CAST(ISNULL(expiry_date,
                                                              '1900-01-01') AS VARCHAR(10))
                                                              + CAST(ISNULL(written_date,
                                                              '1900-01-01') AS VARCHAR(10))
                                                              + CAST(ISNULL(bound_date,
                                                              '1900-01-01') AS VARCHAR(10))
                                                              + CAST(ISNULL(dtGeneralWarrantyExpiryDate,
                                                              '1900-01-01') AS VARCHAR(10))
                                                              + CAST(ISNULL(underwriting_year,
                                                              0) AS VARCHAR(4))
                                                              + CAST(ISNULL(assured_mapping_key,
                                                              0) AS VARCHAR(10))
															  + CAST(ISNULL(business_type_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(reassured_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(broker_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_form_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_term_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(primary_leader_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(secondary_leader_key,
                                                              0) AS VARCHAR(10)) ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    p2.policy_key ,
                        p.external_policy_key AS external_key ,
                        p.external_policy_key AS row_key ,
                        p.policy_name ,
                        p.policy_reference ,
                        p.UMR ,
                        p.branch_mapping_key ,
						p.business_type_key,
                        p.policy_type_mapping_key ,
                        p.policy_status_mapping_key ,
                        p.inception_date ,
                        p.expiry_date ,
                        p.written_date ,
                        p.bound_date ,
                        p.underwriting_year ,
                        p.has_renewal ,
                        p.assured_mapping_key ,
                        p.reassured_mapping_key ,
                        p.broker_mapping_key ,
                        p.policy_form_mapping_key ,
                        p.policy_term_mapping_key ,
                        p.primary_leader_key ,
                        p.secondary_leader_key ,
                        p.underwriter_mapping_key ,
                        p.filcode_2_mapping_key ,
                        p.filcode_4_mapping_key ,
						p.source_key ,
						p.dtGeneralWarrantyExpiryDate ,
						p.dtCancel
              FROM      lloyds_keyed_policies p
                        LEFT JOIN INSIGHT.mapping.policies p2 ON p2.external_key = p.external_policy_key
                                                              AND p2.source_key = p.source_key
                                                              AND p2.end_day_key IS NULL
            ) source_data ;
            




