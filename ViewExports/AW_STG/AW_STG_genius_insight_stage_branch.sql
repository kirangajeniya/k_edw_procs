
CREATE VIEW [genius_insight].[stage_branch] AS

    /**********************************************************************************
	**		Name:	[genius_insight].stage_branch
	**		Desc:	A view to construct all Genius branches
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		07/12/2012		Jeff Devine		Initial version
	**		24/08/2012		Simon Assender	Changed to use source tables instead of raw_branch
	**		
	**********************************************************************************/

    SELECT
        ISNULL(branch_mapping_key, row_number() OVER ( ORDER BY row_key )) AS branch_mapping_key,
        external_key ,
        branch_code ,
        branch_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', branch_name + branch_code)), 3, 32) AS hash_value
    FROM (
        SELECT DISTINCT
            b.branch_mapping_key ,
			NULL as row_key ,
            NULL as external_key ,
			CAST(ZUMA.MAMABN AS VARCHAR(10)) AS branch_code, 
			CAST(ZNNA.NANANM AS VARCHAR(100)) AS branch_name,
            s.source_key
        FROM 
            AW_SRC.[genius_insight].ZUMADF00_Master AS ZUMA
		LEFT JOIN AW_SRC.[genius_insight].ZNNADF00_Name AS ZNNA 
			on ZUMA.MAMABN = ZNNA.NANACD
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.branches b
                ON b.branch_code = ZUMA.MAMABN
                AND b.source_key = s.source_key
        WHERE 1=1
			AND ZUMA.MAMABN <> '        '
            AND s.source_name = 'GENIUS'
    ) source_data
  


