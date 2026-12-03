
CREATE VIEW openbox_insight.[stage_claim_handler]
AS
    /**********************************************************************************
    *
	*		Name:	openbox_insight.stage_claim_handler
	*		Desc:	A view to of all lloyds claimant data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/23/2012		Jef Devine		Initial Version
	*
	*		
	**********************************************************************************/

    SELECT  
        ISNULL(claim_handler_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_handler_mapping_key ,
        external_key ,
        source_key ,
        claim_handler_code ,
        full_name ,
        first_name ,
        last_name ,
        CAST(title as VARCHAR(50)) as title ,
        CAST(email as VARCHAR(50)) as email ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', 
                ISNULL(claim_handler_code, '') +
                ISNULL(full_name, '') +
                ISNULL(first_name, '') +
                ISNULL(last_name, '') +
                ISNULL(title, '') +
                ISNULL(email, '')
            )), 3, 32) AS hash_value
    FROM ( 
        SELECT
            ch.claim_handler_mapping_key,
            e.external_key as external_key,
            e.external_key as row_key,
            s.source_key,
            underwriter_code as claim_handler_code,
            e.underwriter_name as full_name,
            e.underwriter_first_name as first_name,
            e.underwriter_last_name as last_name,
            NULL AS title,
            NULL as email
        FROM 
            AW_STG.openbox_insight.stage_underwriter e
        CROSS JOIN 
            INSIGHT.dbo.sources s
        LEFT JOIN 
            INSIGHT.mapping.claim_handlers ch
                ON ch.external_key = e.external_key
                AND ch.source_key = s.source_key
        WHERE     
            s.source_name = 'OPENBOX'
            AND e.external_key IN (               
                SELECT DISTINCT pa.lUnderwriterContactKey FROM AW_SRC.openbox_insight.Claim cl
                LEFT JOIN AW_SRC.openbox_insight.PolicyActivity pa ON pa.lPolicyKey = cl.lPolicyKey
           )
    ) source_data



