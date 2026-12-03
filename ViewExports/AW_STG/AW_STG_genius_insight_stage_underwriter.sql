
CREATE VIEW [genius_insight].[stage_underwriter]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_underwriter
	**		Desc:	A view for Genius source system's underwriter data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		16/08/2012		Simon Assender	A view for Genius source system's underwriter data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(underwriter_mapping_key, row_number() OVER ( ORDER BY row_key )) AS underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                              ( underwriter_name
                                                              + ISNULL(underwriter_first_name,'NULL')
                                                              + ISNULL(underwriter_last_name,'NULL')
                                                              + to_be_known_as
                                                              + ISNULL(underwriter_code,'NULL') ))),
                          3, 32) AS hash_value
        FROM    (	SELECT  
					NULL AS external_key,
					NULL AS underwriter_mapping_key,
					NULL AS row_key,
					s.source_key,
					DPDPDS AS underwriter_name,
					DPDPC1 AS underwriter_first_name,
					DPDPC2 AS underwriter_last_name,
					UPPER(DPDPDS) AS to_be_known_as,
					DPDPCD AS underwriter_code, 
					NULL AS address_key
					FROM  AW_SRC.[genius_insight].ZHDPDF00_Department c
					CROSS JOIN INSIGHT..sources s
					LEFT JOIN INSIGHT.mapping.underwriters d ON c.DPDPCD = d.underwriter_code
						AND d.source_key = s.source_key
					WHERE     s.source_name = 'GENIUS'
					) source_data
					    


