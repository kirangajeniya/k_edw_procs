
CREATE  VIEW tirs_insight.[stage_injury] AS

    /**********************************************************************************
	**		Name:	tirs_insight.stage_injury
	**		Desc:	A view to construct all TIRS claim statuses
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		05/25/2012		Jeff Devine		Initial version
	**
	**		
	**********************************************************************************/

    SELECT
        ISNULL(injury_mapping_key, row_number() OVER ( ORDER BY row_key )) AS injury_mapping_key,
        external_key ,
        injury_code ,
        injury_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', injury_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            si.injury_mapping_key,
            ic.injury_cd as row_key,
            ic.injury_cd as external_key,
            CAST(ic.injury_cd as VARCHAR(10)) as injury_code,
            ic.desc_txt as injury_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_injury_cds ic
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.injuries si
                ON si.external_key = ic.injury_cd
                AND si.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


