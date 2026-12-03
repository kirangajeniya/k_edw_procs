

CREATE  VIEW [tirs_insight].[stage_policy]
AS
    /**********************************************************************************
	**		Name:	dbo.policy
	**		Desc:	A view to union all source system's policy data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's policies data
	**
	**		
	**********************************************************************************/

    WITH    tirs_keyed_policies
              AS ( SELECT   rp.source_key ,
                            trty_key AS external_policy_key ,
                            trty_nm AS policy_name ,
                            cast(trty_no AS varchar(15)) + und_yr AS policy_reference ,
                            CASE WHEN assumed_ceded_flg = 'A' THEN 1
                                 ELSE 4
                            END AS business_type_key ,
                            ISNULL(UMR,'N/A') AS UMR ,
                            bra.branch_mapping_key ,
                            pol_typ.policy_type_mapping_key ,
                            pol_sta.policy_status_mapping_key ,
                            und_yr AS underwriting_year ,
                            NULL AS has_renewal ,
                            '1900-01-01' AS inception_date ,
                            '1900-01-01' AS expiry_date ,
                            '1900-01-01' AS written_date ,
                            '1900-01-01' AS bound_date ,
                            NULL AS assured_mapping_key ,
                            NULL AS reassured_mapping_key ,
                            NULL AS broker_mapping_key ,
                            NULL AS policy_form_mapping_key ,
                            NULL AS policy_term_mapping_key ,
                            NULL AS primary_leader_mapping_key ,
                            NULL AS secondary_leader_mapping_key ,
                            uws.underwriter_mapping_key ,
                            NULL AS filcode_2_mapping_key ,
                            NULL AS filcode_4_mapping_key ,
                            NULL AS dtCancel
                   FROM     tirs_insight.raw_contract rp
                            LEFT JOIN INSIGHT.mapping.branches bra ON rp.rpt_ofc_cd = bra.external_key
                                                              AND rp.source_key = bra.source_key
                            LEFT JOIN INSIGHT.mapping.underwriters uws ON rp.und_id_current = uws.external_key
                                                              AND rp.source_key = uws.source_key
                            LEFT JOIN INSIGHT.mapping.policy_statuses pol_sta ON rp.status_flg = pol_sta.status_code
                                                              AND rp.source_key = pol_sta.source_key
                            LEFT JOIN INSIGHT.mapping.policy_types pol_typ ON rp.trty_or_fac_flg = pol_typ.policy_type_code
                                                              AND rp.source_key = pol_typ.source_key
							LEFT JOIN aw_stg.tirs_insight.lookup_UMRs umr ON bra.branch_name = umr.external_branch_name 
															  AND und_yr = umr.underwriting_year
		--LEFT JOIN INSIGHT.mapping.business_types bus_typ ON rp.assumed_ceded_flg = bus_type.		AND rp.source_key = pol_typ.source_key	                       
                            
                 )
    SELECT  ISNULL(policy_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_key ,
            source_key ,
            external_key ,
            policy_name ,
            policy_reference ,
            UMR ,
            business_type_key ,
            branch_mapping_key ,
            policy_type_mapping_key ,
            policy_status_mapping_key ,
            inception_date ,
            expiry_date ,
            written_date ,
            bound_date ,
            underwriting_year ,
            has_renewal ,
            assured_mapping_key AS assured_mapping_key ,
            reassured_mapping_key AS reassured_mapping_key ,
            broker_mapping_key AS broker_mapping_key ,
            policy_form_mapping_key AS policy_form_mapping_key ,
            policy_term_mapping_key AS policy_term_mapping_key ,
            primary_leader_mapping_key AS primary_leader_key ,
            secondary_leader_mapping_key AS secondary_leader_key ,
            underwriter_mapping_key AS underwriter_mapping_key ,
            filcode_2_mapping_key AS filcode_2_mapping_key ,
            filcode_4_mapping_key AS filcode_4_mapping_key ,
            dtCancel AS dtCancel ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( CAST(ISNULL(source_key,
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
                                                              + CAST(ISNULL(underwriting_year,
                                                              0) AS VARCHAR(4))
                                                              + CAST(ISNULL(assured_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(reassured_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(broker_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_form_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(policy_term_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(primary_leader_mapping_key,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(secondary_leader_mapping_key,
                                                              0) AS VARCHAR(10)) ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    p2.policy_key ,
                        p.external_policy_key AS external_key ,
                        p.external_policy_key AS row_key ,
                        p.policy_name ,
                        p.policy_reference ,
                        p.UMR ,
                        p.branch_mapping_key ,
                        p.business_type_key ,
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
                        p.primary_leader_mapping_key ,
                        p.secondary_leader_mapping_key ,
                        p.underwriter_mapping_key ,
                        p.filcode_2_mapping_key ,
                        p.filcode_4_mapping_key ,
                        p.dtCancel ,
                        s.source_key
              FROM      tirs_keyed_policies p
                        CROSS JOIN INSIGHT.dbo.sources s
                        LEFT JOIN INSIGHT.mapping.policies p2 ON p2.external_key = p.external_policy_key
                                                              AND p2.source_key = s.source_key
                                                              AND p2.end_day_key IS NULL
              WHERE     s.source_name = 'TIRS'
            ) source_data;
            






