
CREATE VIEW [genius_insight].[stage_claim] AS

/**********************************************************************************
**		Name:	[genius_insight].stage_claim
**		Desc:	Used as the source for the genius claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**      05/31/2012      Jeff Devine     Initial version
**
**		
**********************************************************************************/

WITH genius_keyed_claims AS (
     SELECT
        cl.FAFANO as claim_key,
        CAST(cs.FBFBMN as INT) as claim_section_key,
        null as policy_key, -- need to get this
        cl.FAFANU,
        null as policy_section_key,
        cl.FAFAMR as claim_reference,
        cl.FAFATL as loss_description,	
        dbo.century_date_format_to_date(cl.FAFADL) as date_of_loss,
        dbo.century_date_format_to_date(cl.FAFADA) as advised_date,
        dbo.century_date_format_to_date(clsd.S1DJD1) as closed_date,
        dbo.century_date_format_to_date(cl.FAFADU) as last_update_date, 
        asr.assured_mapping_key,
        br.broker_mapping_key,
        cat.catastrophe_type_mapping_key ,
        cmt.claimant_mapping_key,
        0 as claim_event_mapping_key,
        ch.claim_handler_mapping_key,
        ge.external_key as loss_area_key,
        cst.claim_status_mapping_key,
        lc.loss_cause_mapping_key,
        0 as branch_mapping_key -- need to get this
    FROM
        AW_STG.[genius_insight].raw_claim cl
    LEFT JOIN
        AW_SRC.[genius_insight].ZKFBDF00_ClaimSection cs
            ON cl.FAFANO = cs.FBFANO
    LEFT JOIN
        INSIGHT.mapping.claim_statuses cst
            ON cst.status_code = cl.FAFAMS
			AND cst.source_key = cl.source_key
    LEFT JOIN
		INSIGHT.mapping.claimants cmt
			ON cl.FAFACC = cmt.claimant_code
			AND cl.source_key = cmt.source_key
	LEFT JOIN
		INSIGHT.mapping.catastrophe_types cat
			ON cat.catastrophe_type_code = cl.FAFA1C
			AND cat.source_key = cl.source_key
	LEFT JOIN
		INSIGHT.mapping.claim_handlers ch
			ON cl.FAFAHC = ch.claim_handler_code
			AND cl.source_key = ch.source_key
	LEFT JOIN
	    INSIGHT.mapping.assureds asr
	        ON cl.FAFAIN = asr.assured_code
	        AND cl.source_key = asr.source_key
    LEFT JOIN
        INSIGHT.mapping.brokers br
            ON cl.FAFALB = br.broker_code
            AND cl.source_key = br.source_key
    LEFT JOIN
         INSIGHT.mapping.loss_causes lc
            ON lc.loss_cause_Code = cl.FAFA1L
            AND lc.source_key = cl.source_key
    LEFT JOIN
		AW_SRC.[genius_insight].ZHAADF00_Area ar
			ON ar.AAAACD = cl.FAFAAC
	LEFT JOIN
		INSIGHT.mapping.geo_locations ge
			ON ar.AAAADS = ge.external_name
    LEFT JOIN (
		SELECT S1FANO, MAX(S1DJD1) AS S1DJD1 FROM AW_SRC.[genius_insight].ZKS1DF00_ClaimFinaliseReopenLog
		WHERE S1S1FR IN ('1','L') GROUP BY S1FANO
    ) clsd
		ON clsd.S1FANO = cl.FAFANO
)

SELECT 
    ISNULL(claim_key, row_number() OVER ( ORDER BY row_key )) AS claim_key ,
    external_key,
    source_key,
    claim_section_key, 
    policy_key,
    policy_section_key, 
    claim_reference,
    loss_description,
    date_of_loss,
    advised_date,
    closed_date,  
    last_update_date,
    assured_mapping_key,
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
        s.source_key,
        cs.claim_section_key,
        cs.policy_key,
        cs.policy_section_key,
        cs.claim_reference,
        cs.loss_description,
        cs.date_of_loss,
        cs.advised_date,
        cs.closed_date,
        cs.last_update_date,
        cs.assured_mapping_key,
        cs.broker_mapping_key,
        cs.catastrophe_type_mapping_key,
        cs.claimant_mapping_key,
        cs.claim_event_mapping_key,
        cs.claim_handler_mapping_key,
        cs.loss_area_key,
        cs.claim_status_mapping_key,
        cs.loss_cause_mapping_key,
        cs.branch_mapping_key
    FROM 
        genius_keyed_claims cs
    CROSS JOIN
        INSIGHT..sources s
    LEFT JOIN
        INSIGHT.mapping.claims cl
            ON cl.external_key = cs.claim_key
            AND cl.source_key = s.source_key
            AND cl.modify_datetime IS NULL
    WHERE
        s.source_name = 'GENIUS'
) source_data

