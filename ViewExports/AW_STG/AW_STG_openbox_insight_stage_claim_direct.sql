
CREATE VIEW openbox_insight.[stage_claim_direct] AS

/**********************************************************************************
**		Name:	openbox_insight.stage_claim_direct
**		Desc:   Stages direct-only fact level claim data
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**      05/30/2012      Jeff Devine     Initial version
**
**		
**********************************************************************************/

WITH lloyds_keyed_claims AS (
    SELECT 
        c.claim_key,
        CAST(cl.dtLossTo as DATE) as date_of_loss_to, 
        CAST(ISNULL(cl.dtLossFrom, cl.dtClaimMadeFrom) AS DATE) AS  accident_date,
        CAST(cl.dtReviewed as DATE) as next_review_date,
        CAST(cm.DT_LAST_MVMT as DATE) as last_movement_date,
        na.NAIC_mapping_key as naic_mapping_key
    FROM
        AW_STG.openbox_insight.raw_claim cl
	CROSS JOIN 
		(SELECT source_key FROM AW_EDW.dbo.sources WHERE source_name = 'OPENBOX') s        
	INNER JOIN
		AW_EDW.mapping.claims c
			ON cl.lClaimKey = c.external_key
			AND c.source_key = s.source_key
			AND c.modify_datetime IS NULL
    LEFT JOIN  -- Get last movement date
	    (SELECT  lClaimKey, MAX(dtMovementDate) AS DT_LAST_MVMT FROM aw_src.openbox_insight.ClaimMovement GROUP BY lClaimKey) cm
		    ON cm.lClaimKey = cl.lClaimKey
    LEFT JOIN 
        AW_EDW.mapping.NAICs na -- NAIC Code
		    ON na.external_key = cl.lTypeOfNAICCodeKey
		    AND na.source_key = s.source_key
)   

SELECT 
    ISNULL(claim_key, row_number() OVER ( ORDER BY row_key )) AS claims_direct_key ,
    source_key,
    claim_key,
    date_of_loss_to,
    accident_date,
    next_review_date,
    last_movement_date,
    naic_mapping_key,
    SUBSTRING(master.dbo.fn_varbintohexstr(
		HashBytes('SHA1',( 
		    ISNULL(CAST(date_of_loss_to as VARCHAR(10)),'') 
			+ ISNULL(CAST(accident_date as VARCHAR(10)),'') 
			+ ISNULL(CAST(next_review_date as VARCHAR(10)),'')
			+ ISNULL(CAST(last_movement_date as VARCHAR(10)),'')
			+ ISNULL(CAST(naic_mapping_key as VARCHAR(10)),'')
		  )
		)
	),3, 32) AS hash_value
FROM (
    SELECT
        cd.claims_direct_key,
        cs.claim_key as row_key,
        cs.claim_key,
        s.source_key,
        cs.date_of_loss_to,
        cs.accident_date,
        cs.next_review_date,
        cs.last_movement_date,
        cs.naic_mapping_key
    FROM 
        lloyds_keyed_claims cs
    CROSS JOIN
        AW_EDW.dbo.sources s
    LEFT JOIN
        AW_EDW.mapping.claims_direct cd
            ON cd.claim_key = cs.claim_key
            AND cd.source_key = s.source_key
            AND cd.modify_datetime IS NULL
    WHERE
        s.source_name = 'OPENBOX'
) source_data

