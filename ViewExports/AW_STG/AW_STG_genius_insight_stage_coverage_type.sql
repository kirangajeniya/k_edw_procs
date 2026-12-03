
CREATE VIEW [genius_insight].[stage_coverage_type]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_coverage_type
	**		Desc:	A view for genius source system coverage type
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		19/07/2012		Simon Assender	A view for genius source system coverage types
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(coverage_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS coverage_type_mapping_key ,
            external_key ,
            coverage_type_code ,
            coverage_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( CAST(ISNULL(coverage_type_name,'') AS VARCHAR(30))
																+ CAST(ISNULL(coverage_type_code,'') AS VARCHAR(10)) ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.coverage_type_mapping_key ,
                        NULL AS external_key ,
                        CAST(KTCTCO AS VARCHAR(10)) AS row_key ,
                        CAST(KTCTCO AS VARCHAR(10)) AS coverage_type_code ,
                        CAST(KTCTLN AS VARCHAR(100)) AS coverage_type_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZHKTDF00_CoverageType
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.coverage_types tt ON CAST(KTCTCO AS VARCHAR(10)) = tt.coverage_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 
    



