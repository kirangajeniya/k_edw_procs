
CREATE VIEW tirs_insight.[stage_catastrophe_type] AS

    /**********************************************************************************
	*
	*		Name:	tirs_insight.stage_catastrophe_type
	*		Desc:	A view to construct all TIRS claim catastrophe types
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/23/2012		Jeff Devine		Initial version
	*
	*		
	**********************************************************************************/

    SELECT
        ISNULL(catastrophe_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS catastrophe_type_mapping_key,
        external_key ,
        catastrophe_type_code ,
        catastrophe_type_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', catastrophe_type_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            ca.catastrophe_type_mapping_key,
            ct.cat_key as external_key,
            ct.cat_key as row_key,
            CONVERT(VARCHAR(10),ct.cat_key) as catastrophe_type_code,
            ct.cat_nm as catastrophe_type_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_cat ct
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.catastrophe_types ca
                ON ca.external_key = ct.cat_key
                AND ca.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


