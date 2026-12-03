
CREATE  VIEW tirs_insight.[stage_alea_type] AS

    /**********************************************************************************
	*
	*		Name:	tirs_insight.stage_alea_type
	*		Desc:	A view to construct all TIRS alea type codes
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/29/2012		Jeff Devine		Initial version
	*
	*		
	**********************************************************************************/

    SELECT
        ISNULL(alea_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS alea_type_mapping_key,
        external_key ,
        alea_type_code ,
        alea_type_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', alea_type_code + alea_type_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            na.alea_type_mapping_key,
			a.alae_cd as external_key,
			a.alae_cd as row_key,
			CAST(a.alae_cd as VARCHAR(10)) as alea_type_code,
			a.desc_txt as alea_type_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_alae_cds a
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
			INSIGHT.mapping.alea_types na
                ON na.external_key = a.alae_cd
                AND na.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data


