
CREATE  VIEW tirs_insight.[stage_line_of_business] AS

    /**********************************************************************************
	**		Name:	tirs_insight.stage_line_of_business
	**		Desc:	A view to construct all TIRS line of business codes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		07/20/2012		Jeff Devine		Initial version
	**
	**		
	**********************************************************************************/

    SELECT
        ISNULL(line_of_business_mapping_key, row_number() OVER ( ORDER BY row_key )) AS line_of_business_mapping_key,
        external_key ,
        line_of_business_code ,
        line_of_business_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', line_of_business_name + line_of_business_code)), 3, 32) AS hash_value
    FROM (
        SELECT
            sl.line_of_business_mapping_key,
            lob.lob_cd as row_key,
            lob.lob_cd as external_key,
            CAST(lob.lob_cd as VARCHAR(10)) as line_of_business_code,
            lob.desc_txt as line_of_business_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_lob_cds lob
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.line_of_business sl
                ON sl.external_key = lob.lob_cd
                AND sl.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


