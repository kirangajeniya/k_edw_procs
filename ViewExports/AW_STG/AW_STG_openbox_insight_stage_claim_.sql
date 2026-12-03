
CREATE VIEW openbox_insight.[stage_claim_]
AS
    /**********************************************************************************
**		Name:	openbox_insight.stage_claim
**		Desc:	Used as the source for the openbox claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**		18/08/2011		Neil Reilly		A view to present the openbox claim 
**										data as it appears in the source tables.
**		03/28/2012		Jeff Devine		Refactor
**      05/28/2012      Jeff Devine     Major refactor to match the policy pattern
**		
**********************************************************************************/


WITH    openbox_keyed_claims
          AS ( SELECT   cl.lClaimKey AS claim_key ,
                        --cse.lClaimSectionKey AS claim_section_key ,
                        p.policy_key ,
                        p.policy_mapping_key ,
                        ps.policy_section_key ,
                        ps.policy_section_mapping_key ,
                        psd.policy_section_detail_key ,
                        psd.policy_section_detail_mapping_key ,
                        cl.sClaimReference AS claim_reference ,
                        cl.sClaimDescription AS loss_description ,
                        CAST(ISNULL(cl.dtLossFrom, cl.dtClaimMadeFrom) AS DATE) AS date_of_loss ,
                        CAST(cl.dtClaim1stReported AS DATE) AS advised_date ,
                        CAST(cl.dtBureauClosed AS DATE) AS closed_date ,
                        CAST(NULL AS DATE) AS last_update_date ,
                        asu.assured_mapping_key ,
                        br.broker_mapping_key ,
                        ct.catastrophe_type_mapping_key ,
                        cla.assured_mapping_key AS claimant_mapping_key ,
                        ce.claim_event_mapping_key ,
                        ch.claim_handler_mapping_key ,
                        loc.geo_location_mapping_key AS loss_area_mapping_key ,
                        cs.claim_status_mapping_key ,
                        NULL AS loss_cause_mapping_key ,
                        p.branch_mapping_key ,
                        cl.source_key ,
                        rc.risk_code_mapping_key ,
						cl.sUMR AS UMR
    --SELECT count(*)
               FROM     AW_STG.openbox_insight.raw_claim cl
                        LEFT JOIN INSIGHT.mapping.policies p -- Used to identify policies we don't want to include
                        ON cl.lPolicyKey = p.external_key
                           AND cl.source_key = p.source_key
                           AND p.end_day_key IS NULL -- Only include the lastest policy entry
                        LEFT JOIN aw_stg.openbox_insight.raw_policy rp ON cl.lpolicykey = rp.lpolicykey						
						LEFT JOIN INSIGHT.mapping.risk_codes rc ON cl.lOrigTypeOfRiskCodeKey = rc.external_key
                                                              AND cl.source_key = rc.source_key
                        LEFT JOIN INSIGHT.mapping.policy_sections ps ON cl.lPolicySectionKey = ps.external_original_section_key
                                                              AND cl.source_key = ps.source_key
                                                              AND ps.end_day_key IS NULL -- Only include the lastest policy entry
                        LEFT JOIN INSIGHT.mapping.policy_section_details psd ON cl.lPolicySectionKey = psd.external_original_section_key
                                                              AND rc.risk_code_mapping_key = psd.risk_code_mapping_key
                                                              AND cl.source_key = ps.source_key
                                                              AND psd.end_day_key IS NULL -- Only include the lastest policy entry
                        LEFT JOIN INSIGHT.mapping.brokers br -- Broker Information
                        ON cl.lBrokerKey = br.external_key
                           AND cl.source_key = br.source_key
						   AND br.modify_datetime IS NULL 
                        LEFT JOIN INSIGHT.mapping.catastrophe_types ct -- CAT Code
                        ON cl.lCatCodeKey = ct.external_key
                           AND cl.source_key = ct.source_key
                        LEFT JOIN INSIGHT.mapping.claim_events ce -- Claim Event Info
                        ON cl.lEventKey = ce.external_key
                           AND cl.source_key = ce.source_key
                        LEFT JOIN -- Load claim status codes
                        INSIGHT.mapping.claim_statuses cs ON cs.status_code = cl.sBureauStatus
                                                             AND cs.source_key = cl.source_key
						
                        LEFT JOIN -- Load key for assured (claimant in this context)
                        INSIGHT.mapping.assureds cla ON cla.external_key = rp.lOriginalInsuredContactKey
                                                        AND cla.source_key = cl.source_key
                        LEFT JOIN -- Load key for assured (claimant in this context)
                        INSIGHT.mapping.assureds asu ON asu.external_key = rp.lInsuredPersonKey
                                                        AND asu.source_key = cl.source_key
                        LEFT JOIN INSIGHT.mapping.claim_handlers ch ON ch.external_key = rp.lUnderwriterContactKey
                                                              AND ch.source_key = cl.source_key
                        LEFT JOIN -- Get Loss Area
                        INSIGHT.mapping.geo_locations loc ON loc.external_name = cl.sLocationDescription
                                                             AND loc.source_key = cl.source_key
---    LEFT JOIN -- Get Branch Key
--        INSIGHT.mapping.branches b
--            ON b.external_key = p.branch_mapping_key
--            AND b.source_key = cl.source_key
             )
    SELECT  ISNULL(claim_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS claim_key ,
            external_key ,
            source_key ,
            --claim_section_key ,
            policy_key ,
            policy_mapping_key ,
            policy_section_key ,
            policy_section_mapping_key ,
            policy_section_detail_key ,
            policy_section_detail_mapping_key ,
            claim_reference ,
            loss_description ,
            date_of_loss ,
            advised_date ,
            closed_date ,
            last_update_date ,
            assured_mapping_key ,
            broker_mapping_key ,
            catastrophe_type_mapping_key ,
            claimant_mapping_key ,
            claim_event_mapping_key ,
            claim_handler_mapping_key ,
            loss_area_mapping_key ,
            claim_status_mapping_key ,
            loss_cause_mapping_key ,
            branch_mapping_key ,
            risk_code_mapping_key ,
			UMR ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( ISNULL(CAST(closed_date AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(date_of_loss AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(broker_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(catastrophe_type_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(claimant_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(claim_handler_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(loss_area_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(claim_status_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + CAST (external_key AS VARCHAR(10)) ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    cl.claim_key ,
                        cs.claim_key AS external_key ,
                        cs.claim_key AS row_key ,
                        cs.source_key ,
                        --cs.claim_section_key ,
                        cs.policy_key ,
                        cs.policy_mapping_key ,
                        cs.policy_section_key ,
                        cs.policy_section_mapping_key ,
                        cs.policy_section_detail_key ,
                        cs.policy_section_detail_mapping_key ,
                        cs.claim_reference ,
                        cs.loss_description ,
                        cs.date_of_loss ,
                        cs.advised_date ,
                        cs.closed_date ,
                        cs.last_update_date ,
                        cs.assured_mapping_key ,
                        cs.broker_mapping_key ,
                        cs.catastrophe_type_mapping_key ,
                        cs.claimant_mapping_key ,
                        cs.claim_event_mapping_key ,
                        cs.claim_handler_mapping_key ,
                        cs.loss_area_mapping_key ,
                        cs.claim_status_mapping_key ,
                        cs.loss_cause_mapping_key ,
                        cs.branch_mapping_key ,
                        cs.risk_code_mapping_key ,
						cs.UMR
              FROM      openbox_keyed_claims cs
                        LEFT JOIN INSIGHT.mapping.claims cl ON cl.external_key = cs.claim_key
                                                              AND cl.risk_code_mapping_key = cs.risk_code_mapping_key
                                                              AND cl.source_key = cs.source_key
                                                              AND cl.end_day_key IS NULL
            ) source_data

