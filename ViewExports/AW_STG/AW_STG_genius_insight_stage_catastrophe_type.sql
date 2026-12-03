
CREATE VIEW [genius_insight].[stage_catastrophe_type] AS

    /**********************************************************************************
	*
	*		Name:	[genius_insight].stage_catastrophe_type
	*		Desc:	A view to construct all genius claim catastrophe types
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		06/12/2012		Jeff Devine		Initial version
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
            NULL as external_key,
            ct.FFFFCD as row_key,
            ct.FFFFCD as catastrophe_type_code,
            ct.FFFFDS as catastrophe_type_name,
            s.source_key
        FROM 
            AW_SRC.[genius_insight].ZKFFDF00_Catastrophe ct
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.catastrophe_types ca
                ON ca.catastrophe_type_code = ct.FFFFCD
                AND ca.source_key = s.source_key
        WHERE
            s.source_name = 'GENIUS'
    ) source_data
  


