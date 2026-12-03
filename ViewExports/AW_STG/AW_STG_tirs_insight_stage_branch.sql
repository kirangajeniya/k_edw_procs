
CREATE  VIEW tirs_insight.[stage_branch] AS

    /**********************************************************************************
	**		Name:	tirs_insight.stage_branch
	**		Desc:	A view to construct all TIRS branches
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		07/12/2012		Jeff Devine		Initial version
	**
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
        SELECT
            b.branch_mapping_key ,
            ro.rpt_ofc_cd as row_key ,
            ro.rpt_ofc_cd as external_key ,
            ro.rpt_ofc_cd as branch_code ,
            ro.rpt_ofc_nm as branch_name ,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_rpt_ofc ro
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.branches b
                ON b.branch_code = ro.rpt_ofc_cd
                AND b.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


