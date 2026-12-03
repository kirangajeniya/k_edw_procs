
CREATE VIEW [genius_insight].[stage_revenue_type]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_revenue_type
	**		Desc:	A view for Genius source system's revenue_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/16/2012		Simon Assender	A view view for Genius source system's revenue_type data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(revenue_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS revenue_type_mapping_key ,
            external_key ,
            revenue_type_code ,
            revenue_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( revenue_type_code
                                                              + revenue_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.revenue_type_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(IAAMCD AS VARCHAR(10)) AS revenue_type_code ,
                        CAST(IAAMDS AS VARCHAR(100)) AS revenue_type_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ICRUREP_INCASRevenueCode
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.revenue_types tt ON CAST(IAAMCD AS VARCHAR(10)) = tt.revenue_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data  
    


