
CREATE VIEW tirs_insight.[stage_claim_statuses] AS

    /**********************************************************************************
	**		Name:	tirs_insight.stage_claim_statuses
	**		Desc:	A view to construct all TIRS claim statuses
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		05/22/2012		Jeff Devine		Initial version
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
            SELECT 1 as row_key, 'O' as status_code, 'Open' as status_name
            UNION
            SELECT 2 as row_key, 'C' as status_code, 'Closed' as status_name
        ) st
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.claim_statuses ms
                ON ms.status_code = st.status_code
                AND ms.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


