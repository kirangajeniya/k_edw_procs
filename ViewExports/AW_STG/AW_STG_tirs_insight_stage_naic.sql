
CREATE  VIEW tirs_insight.[stage_naic] AS

    /**********************************************************************************
	*
	*		Name:	tirs_insight.stage_naic
	*		Desc:	A view to construct all TIRS NAIC codes
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/24/2012		Jeff Devine		Initial version
	*
	*		
	**********************************************************************************/

    SELECT
        ISNULL(NAIC_mapping_key, row_number() OVER ( ORDER BY row_key )) AS NAIC_mapping_key,
        external_key ,
        NAIC_code ,
        NAIC_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', NAIC_code + NAIC_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            na.NAIC_mapping_key,
			n.naics_key as external_key,
			n.naics_key as row_key,
			n.naics_cd as NAIC_code,
			n.desc_txt as NAIC_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_naics_cds n
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
			INSIGHT.mapping.NAICs na
                ON na.external_key = n.naics_key
                AND na.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data

  


