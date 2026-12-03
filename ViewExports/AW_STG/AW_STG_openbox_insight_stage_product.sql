
CREATE VIEW openbox_insight.[stage_product]
AS
    /**********************************************************************************
	**		Name:	dbo.product
	**		Desc:	A view to union all source system's products data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's products data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(product_mapping_key, row_number() OVER ( ORDER BY row_key )) AS product_mapping_key ,
            external_key ,
            product_code ,
            product_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( product_code
                                                              + product_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.product_mapping_key ,
                        lTypeOfReportingLayerKey AS external_key ,
                        lTypeOfReportingLayerKey AS row_key ,
                        CAST(rl.sCode AS VARCHAR(10)) AS product_code ,
                        CAST(sReportingLayer AS VARCHAR(100)) AS product_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfReportingLayer rl
                        LEFT JOIN AW_SRC.openbox_insight.TypeOfProductgroup pg ON rl.lTypeOfProductGroupKey = pg.lTypeOfProductGroupKey
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.products d ON CAST(rl.sCode AS VARCHAR(10)) = d.product_code
                                                              AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
                        AND ( pg.sCode <> 'RI'
                              OR pg.scode IS NULL
                            )
            ) source_data  
    


