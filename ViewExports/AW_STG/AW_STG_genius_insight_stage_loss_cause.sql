
CREATE VIEW [genius_insight].[stage_loss_cause] AS

    /**********************************************************************************
	**		Name:	[genius_insight].stage_loss_cause
	**		Desc:	A view to construct all genius loss cause codes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		06/15/2012		Jeff Devine		Initial version
	**
	**		
	**********************************************************************************/

    SELECT
        ISNULL(loss_cause_mapping_key, row_number() OVER ( ORDER BY row_key )) AS loss_cause_mapping_key,
        external_key ,
        loss_cause_code ,
        loss_cause_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', loss_cause_code + loss_cause_name )), 3, 32) AS hash_value
    FROM (
        SELECT
            lc.loss_cause_mapping_key,
            l.FQFQCD as row_key,
            NULL as external_key,
            l.FQFQCD as loss_cause_code,
            l.FQFQDS as loss_cause_name,
            s.source_key
		FROM 
            AW_SRC.[genius_insight].ZKFQDF00_LossAnalysis1 l
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.loss_causes lc
                ON lc.loss_cause_code = l.FQFQCD
                AND lc.source_key = s.source_key
        WHERE
            s.source_name = 'GENIUS'
    ) source_data
  


