
CREATE VIEW [genius_insight].[stage_claim_status] AS

    /**********************************************************************************
	**		Name:	[genius_insight].stage_claim_status
	**		Desc:	A view to construct all Genius claim statuses
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		06/06/2012		Jeff Devine		Initial version
	**
	**		
	**********************************************************************************/

    SELECT
        ISNULL(claim_status_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_status_mapping_key,
        external_key ,
        status_code ,
        status_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', status_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            ms.claim_status_mapping_key,
            null as external_key,
            st.status_code,
            st.row_key,
            st.status_name,
            s.source_key
        FROM (
            SELECT 1 as row_key, '10' as status_code, 'Incomplete' as status_name
            UNION
            SELECT 2 as row_key, '11' as status_code, 'Active' as status_name
            UNION
            SELECT 3 as row_key, '12' as status_code, 'Reopened - Active' as status_name
            UNION
            SELECT 4 as row_key, '13' as status_code, 'Reopened - Incomplete' as status_name
            UNION
            SELECT 5 as row_key, '14' as status_code, 'Finalised' as status_name
            UNION
            SELECT 6 as row_key, '15' as status_code, 'First & Final' as status_name
            UNION
            SELECT 7 as row_key, '16' as status_code, 'U/A Now Attached' as status_name
        ) st
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.claim_statuses ms
                ON ms.status_code = st.status_code
                AND ms.source_key = s.source_key
        WHERE
            s.source_name = 'GENIUS'
    ) source_data
  


