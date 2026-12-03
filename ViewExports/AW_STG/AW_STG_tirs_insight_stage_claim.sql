
CREATE VIEW tirs_insight.[stage_claim] AS

/**********************************************************************************
 * NOTE - This has been temporarily named tirs_insight.stage_claims due to a name clash
 *        with an existing AW_STG proc which does the RT Delta load. This should
 *        be renamed back to the singular once the proc has been phased out.
 *        Also note the file storing this view is properly named (singular) for
 *        continuity in SVN logs.
 *
**********************************************************************************/

/**********************************************************************************
**		Name:	tirs_insight.stage_claim
**		Desc:	Used as the source for the tirs claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		05/22/2012		Jeff Devine		Initial version
**      05/28/2012      Jeff Devine     Refactor to match new pattern
**
**		
**********************************************************************************/

WITH tirs_keyed_claims AS (
     SELECT 
	    cl.clm_key as claim_key,
	    cl.section_key as claim_section_key,
	    p.policy_key ,
	    p.policy_mapping_key ,
	    null as policy_section_key,
	    NULL AS policy_section_mapping_key,
	    cl.clm_key as claim_reference,
	    CAST(cn.loss_desc as VARCHAR(100)) as loss_description,
	    CAST(loss_dt AS DATE) as date_of_loss,
	    CAST(rpt_dt AS DATE) as advised_date,
	    CAST(ced_close_dt as DATE) as closed_date,
	    CAST(cl.touch_dt AS DATE) as last_update_date,
	    --asr.assured_mapping_key,
	    tr.brkr_key as broker_mapping_key,
	    ct.catastrophe_type_mapping_key ,
	    ca.claimant_mapping_key,
	    null as claim_event_mapping_key,
	    ch.claim_handler_mapping_key,
	    geo_location_mapping_key as loss_area_key,
	    cs.claim_status_mapping_key,
	    lc.loss_cause_mapping_key,
	    b.branch_mapping_key,
	    cl.source_key
    FROM
	    AW_STG.tirs_insight.raw_claim cl
	LEFT JOIN INSIGHT.mapping.policies p 
		ON cl.trty_key = p.external_key AND cl.source_key = p.source_key AND p.end_day_key is NULL 
    LEFT JOIN
	    AW_SRC.tirs_insight.claim_notes cn 
		    ON cl.clm_key = cn.clm_key
    LEFT JOIN
        AW_SRC.tirs_insight.trty_master tr
            ON cl.trty_key = tr.trty_key
   -- LEFT JOIN
   -- 	INSIGHT.mapping.assureds asr
			--ON asr.assured_name = cl.insured  
			--AND asr.source_key = cl.source_key   
    LEFT JOIN
        INSIGHT.mapping.claimants ca
           ON ca.claimant_name = cl.claimant
           	AND ca.source_key = cl.source_key     
    LEFT JOIN
        INSIGHT.mapping.claim_statuses cs
            ON cl.status_flg = cs.status_code
            AND cs.source_key = cl.source_key
    LEFT JOIN
        INSIGHT.mapping.claim_handlers ch
            ON ch.external_key = cl.examiner
            AND ch.source_key = cl.source_key
	LEFT JOIN
		AW_SRC.tirs_insight.xrf_country cnt
			ON cl.country_cd = cnt.country_cd
	LEFT JOIN
		INSIGHT.mapping.geo_locations geo
			ON cnt.desc_txt = geo.external_name
    LEFT JOIN
        AW_SRC.tirs_insight.claim_cat cc
            ON cc.clm_key = cl.clm_key
    LEFT JOIN
        INSIGHT.mapping.catastrophe_types ct
            ON CONVERT(varchar(10),cc.cat_key) = ct.catastrophe_type_code
            AND ct.source_key = cl.source_key
    LEFT JOIN
        INSIGHT.mapping.loss_causes lc
            ON lc.external_key = cl.nature_cd
            AND lc.source_key = cl.source_key
    LEFT JOIN
        INSIGHT.mapping.branches b
            ON b.branch_code = cl.rpt_ofc_cd
            AND b.source_key = cl.source_key            

)

SELECT 
    ISNULL(claim_key, row_number() OVER ( ORDER BY row_key )) AS claim_key ,
    external_key,
    source_key,
    claim_section_key, 
    policy_key,
    policy_mapping_key,
    policy_section_key,
    policy_section_mapping_key ,
    claim_reference,
    loss_description,
    date_of_loss,
    advised_date,
    closed_date,  
    last_update_date,
    --assured_mapping_key,
    broker_mapping_key,
    catastrophe_type_mapping_key,
    claimant_mapping_key,
    claim_event_mapping_key,
    claim_handler_mapping_key,
    loss_area_key,
    claim_status_mapping_key,
    loss_cause_mapping_key,
    branch_mapping_key,
    SUBSTRING(master.dbo.fn_varbintohexstr(
		HashBytes('SHA1',( 
		    ISNULL(CAST(closed_date as VARCHAR(10)),'') 
			+ ISNULL(CAST(date_of_loss as VARCHAR(10)),'') 
			+ ISNULL(CAST(broker_mapping_key as VARCHAR(10)),'')
			+ ISNULL(CAST(branch_mapping_key as VARCHAR(10)), '')
			+ ISNULL(CAST(catastrophe_type_mapping_key as VARCHAR(10)),'')
			+ ISNULL(CAST(claimant_mapping_key as VARCHAR(10)),'')
			+ ISNULL(CAST(claim_handler_mapping_key as VARCHAR(10)),'')
            + ISNULL(CAST(loss_area_key as VARCHAR(10)),'') 			
			+ ISNULL(CAST(claim_status_mapping_key as VARCHAR(10)),'')
			+ CAST (external_key as VARCHAR(10))
		  )
		)
	),3, 32) AS hash_value
FROM (
    SELECT
        cl.claim_key ,
        cs.claim_key as external_key,
        cs.claim_key as row_key,
        cs.claim_section_key,
    cs.policy_key,
    cs.policy_mapping_key,
    cs.policy_section_key,
    cs.policy_section_mapping_key ,
        cs.claim_reference,
        cs.loss_description,
        cs.date_of_loss,
        cs.advised_date,
        cs.closed_date,
        cs.last_update_date,
        --cs.assured_mapping_key,
        cs.broker_mapping_key,
        cs.catastrophe_type_mapping_key,
        cs.claimant_mapping_key,
        cs.claim_event_mapping_key,
        cs.claim_handler_mapping_key,
        cs.loss_area_key,
        cs.claim_status_mapping_key,
        cs.loss_cause_mapping_key, 
        cs.branch_mapping_key,
        cs.source_key
    FROM 
        tirs_keyed_claims cs
    LEFT JOIN
        INSIGHT.mapping.claims cl
            ON cl.external_key = cs.claim_key
            AND cl.source_key = cs.source_key
            AND cl.modify_datetime IS NULL
      
) source_data


