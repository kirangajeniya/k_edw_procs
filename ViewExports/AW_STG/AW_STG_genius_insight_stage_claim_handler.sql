
CREATE VIEW [genius_insight].[stage_claim_handler]
AS
    /**********************************************************************************
    *
	*		Name:	[genius_insight].stage_handler
	*		Desc:	A view to of all Genius handler data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		06/05/2012		Jeff Devine		Initial Version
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
        title ,
        email ,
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
		SELECT DISTINCT
			c.claim_handler_mapping_key,
			NULL as external_key, 	
			cl.FAFAHC as row_key,
            s.source_key,
            cl.FAFAHC as claim_handler_code,
            na.NANANM as full_name,
            CAST(NULL as VARCHAR(10)) as first_name,
			CAST(NULL as VARCHAR(10)) as last_name, 
			CAST(NULL as VARCHAR(10)) as title,
            CAST(NULL as VARCHAR(10)) as email
		FROM  
			AW_SRC.[genius_insight].ZKFADF00_ClaimMaster cl 
		INNER JOIN
			AW_SRC.[genius_insight].ZNNADF00_Name na 
				ON cl.FAFAHC = na.NANACD 
        CROSS JOIN 
            INSIGHT.dbo.sources s
        LEFT JOIN 
            INSIGHT.mapping.claim_handlers c
                ON cl.FAFAHC = c.claim_handler_code
                AND s.source_key = c.source_key
        WHERE     
            s.source_name = 'GENIUS'
    ) source_data  
    


