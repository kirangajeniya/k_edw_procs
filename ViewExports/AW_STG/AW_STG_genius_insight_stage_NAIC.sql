
CREATE VIEW [genius_insight].[stage_NAIC]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_currencies
	**		Desc:	A view for genius source NAIC
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		09/08/2012		Simon Assender	A view for genius source NAIC
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(NAIC_mapping_key, row_number() OVER ( ORDER BY row_key )) AS NAIC_mapping_key ,
            external_key ,
            NAIC_code ,
			NAIC_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( NAIC_code + NAIC_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    DISTINCT tt.NAIC_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(N8AT05 AS VARCHAR(100)) AS NAIC_code ,
                        CAST(N8AT05 AS VARCHAR(100)) AS NAIC_name ,
                        s.source_key
              FROM       

			  AW_SRC.[genius_insight].ZNN8DF00_AdditionalDetails
	          CROSS JOIN INSIGHT..sources s
              LEFT JOIN INSIGHT.mapping.NAICs tt ON CAST(N8AT05 AS VARCHAR(10)) = tt.NAIC_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 


