
CREATE  VIEW tirs_insight.[stage_assured] AS

/**********************************************************************************
**		Name:	tirs_insight.stage_assured
**		Desc:   Stages Genius assured data
**
**		Date:			Author:			Description:
**		----------		-----------		------------------------------------------
**		06/13/2012		Jeff Devine		Initial version
**
**		
**********************************************************************************/

SELECT 
    ISNULL(assured_mapping_key, row_number() OVER ( ORDER BY row_key )) AS assured_mapping_key ,
    external_key,
    source_key,
    legal_name,
    assured_code, -- Note that TIRS does not have a proper insured/assured code structure, just a text field
    assured_name,
    assured_reference,
    to_be_known_as,
    DnB_number,
    address_key,
    SUBSTRING(master.dbo.fn_varbintohexstr(
		HashBytes('SHA1',( 
		    ISNULL(CAST(legal_name as VARCHAR(10)),'') 
			+ ISNULL(CAST(assured_name as VARCHAR(10)),'')
		  )
		)
	),3, 32) AS hash_value
FROM (
    SELECT
        a.assured_mapping_key,
        NULL as external_key,
        cs.insured as row_key,
        s.source_key,
        cs.insured as legal_name,
        CAST(NULL as VARCHAR(10)) as assured_code, -- This must be cast or the upstream view will type corece this into an INT
		cs.insured as assured_name,
		cs.insured as assured_reference,
		cs.insured as to_be_known_as,
		NULL as DnB_number,
		NULL as address_key
    FROM (
      SELECT DISTINCT insured FROM AW_SRC.tirs_insight.claim
    ) cs
        CROSS JOIN (SELECT top 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'TIRS') AS s                        
    LEFT JOIN
		INSIGHT.mapping.assureds a
            ON cs.insured = a.assured_name
            AND s.source_key = a.source_key

) source_data

