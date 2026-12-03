
CREATE VIEW [openbox_insight].[stage_naic] AS

    /**********************************************************************************
	*
	*		Name:	openbox.stage_naic
	*		Desc:	A view to construct all lloyds NAIC codes
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/24/2012		Jeff Devine		Initial version
	*
	*		
	**********************************************************************************/

    SELECT
        ISNULL(NAIC_mapping_key, row_number() OVER ( ORDER BY row_key )) AS NAIC_mapping_key,
        external_key ,
        NAIC_code ,
        NAIC_name ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', NAIC_code + NAIC_name)), 3, 32) AS hash_value
    FROM (
        SELECT
            na.NAIC_mapping_key,
			n.lTypeOfNAICCodeKey as external_key,
			n.lTypeOfNAICCodeKey as row_key,
			n.sCode as NAIC_code,
			n.sNAICCode as NAIC_name,
            s.source_key
        FROM 
            AW_SRC.openbox_insight.TypeOfNAICCode n
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
			INSIGHT.mapping.NAICs na
                ON na.external_key = n.lTypeOfNAICCodeKey
                AND na.source_key = s.source_key
        WHERE
            s.source_name = 'OPENBOX'
    ) source_data
  


