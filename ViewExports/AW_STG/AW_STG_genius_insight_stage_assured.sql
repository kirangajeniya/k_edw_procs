
CREATE VIEW [genius_insight].[stage_assured] AS

/**********************************************************************************
**		Name:	[genius_insight].stage_assured
**		Desc:   Stages Genius assured data
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**		06/12/2012		Jeff Devine		Initial version
**
**		
**********************************************************************************/

SELECT 
    ISNULL(assured_mapping_key, row_number() OVER ( ORDER BY row_key )) AS assured_mapping_key ,
    external_key,
    source_key,
    legal_name,
    assured_code,
    assured_name,
    assured_reference,
    to_be_known_as,
    DnB_number,
    address_key,
    SUBSTRING(master.dbo.fn_varbintohexstr(
		HashBytes('SHA1',( 
		    ISNULL(CAST(legal_name as VARCHAR(100)),'') 
			+ ISNULL(CAST(assured_code as VARCHAR(100)),'') 
			+ ISNULL(CAST(assured_name as VARCHAR(100)),'')
			+ ISNULL(CAST(end_no as VARCHAR(3)),'')
		  )
		)
	),3, 32) AS hash_value
FROM (
    SELECT DISTINCT
        a.assured_mapping_key,
        NULL as external_key,
        cs.NCNACD as row_key,
        s.source_key,
        cs.NCLHNM as legal_name,
        cs.NCNACD as assured_code,
		cs.NCLHNM as assured_name,
		cs.NCLHNM as assured_reference,
		cs.NCLHNM as to_be_known_as,
		NULL as DnB_number,
		NULL as address_key,
		cs.NCEDSQ AS end_no
    FROM 
        AW_SRC.[genius_insight].ZNNCDF00_CompanyDetail cs

        CROSS JOIN (SELECT top 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'GENIUS') AS s 
    LEFT JOIN
		INSIGHT.mapping.assureds a
            ON cs.NCNACD = a.assured_code
            AND s.source_key = a.source_key
			INNER JOIN 	(SELECT MAX(NCEDSQ) AS NCEDSQ, NCNACD  FROM AW_SRC.[genius_insight].ZNNCDF00_CompanyDetail GROUP BY NCNACD ) AS m ON cs.NCEDSQ = m.NCEDSQ AND cs.NCNACD = m.NCNACD
	WHERE

         cs.NCLHNM NOT IN ('','?')
) source_data

