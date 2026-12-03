
CREATE VIEW openbox_insight.[stage_revenue_type]
AS
    /**********************************************************************************
	**		Name:	dbo.revenue_type
	**		Desc:	A view to union all source system's revenue_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's revenue_type data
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
                        lTypeOfDeductionkey AS external_key ,
                        lTypeOfDeductionkey AS row_key ,
                        CAST(lTypeOfDeductionkey AS VARCHAR(10)) AS revenue_type_code ,
                        CAST(sDeduction AS VARCHAR(100)) AS revenue_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfDeduction
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.revenue_types tt ON CAST(lTypeOfDeductionkey AS VARCHAR(10)) = tt.revenue_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


