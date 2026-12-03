
CREATE VIEW [genius_insight].[stage_PUC]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_PUC
	**		Desc:	A view for Genius source system's PUC data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**
	**		08/15/2012		Simon Assender  A view to get Genius PUC's
	**		
	**********************************************************************************/


    SELECT  ISNULL(PUC_mapping_key, row_number() OVER ( ORDER BY row_key )) AS PUC_mapping_key ,
            external_key ,
            PUC_code ,
            PUC_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( PUC_code
                                                              + PUC_name ))),
                      3, 32) AS hash_value
    FROM    (	SELECT    d.PUC_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
						Z_C3.C3C3CD AS PUC_Code, 
						Z_C3.C3C3DS AS PUC_name,
						s.source_key
				FROM	AW_SRC.[genius_insight].ZHC3DF00_Class3 AS Z_C3 
				CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.PUCs d ON CAST(Z_C3.C3C3CD AS VARCHAR(10)) = d.PUC_code
                                                           AND d.source_key = s.source_key
				WHERE     s.source_name = 'GENIUS'
				) source_data  



