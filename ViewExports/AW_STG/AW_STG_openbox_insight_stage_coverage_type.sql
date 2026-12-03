
CREATE VIEW openbox_insight.[stage_coverage_type]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_coverage_type
	**		Desc:	A view to union all source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's line of business data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(coverage_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS coverage_type_mapping_key ,
            external_key ,
            coverage_type_code ,
            coverage_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( coverage_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.coverage_type_mapping_key ,
                        lTypeOfCoverageKey AS external_key ,
                        lTypeOfCoverageKey AS row_key ,
                        CAST(scode AS VARCHAR(10)) AS coverage_type_code ,
                        CAST(sCoverage AS VARCHAR(100)) AS coverage_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfCoverage
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.coverage_types tt ON CAST(scode AS VARCHAR(10)) = tt.coverage_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data 
    


