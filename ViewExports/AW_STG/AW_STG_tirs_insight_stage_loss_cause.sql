
CREATE  VIEW tirs_insight.[stage_loss_cause] AS

    /**********************************************************************************
	**		Name:	tirs_insight.stage_loss_cause
	**		Desc:	A view to construct all TIRS claim statuses
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		05/25/2012		Jeff Devine		Initial version
	**		06/15/2012		Jeff Devine		Renamed to match other systems
	**
	**		
	**********************************************************************************/

    SELECT
        ISNULL(loss_cause_mapping_key, row_number() OVER ( ORDER BY loss_cause_mapping_key )) AS loss_cause_mapping_key,
        external_key ,
        loss_cause_code ,
        loss_cause_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', loss_cause_code + loss_cause_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            lc.loss_cause_mapping_key,
            l.nature_cd as row_key,
            l.nature_cd as external_key,
            CAST(l.nature_cd as VARCHAR(10)) as loss_cause_code,
            l.desc_txt as loss_cause_name,
            s.source_key
        FROM 
            AW_SRC.tirs_insight.xrf_nature_cds l
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.loss_causes lc
                ON lc.external_key = l.nature_cd
                AND lc.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
  


