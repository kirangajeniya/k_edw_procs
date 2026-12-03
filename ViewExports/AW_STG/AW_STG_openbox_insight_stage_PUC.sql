
CREATE VIEW openbox_insight.[stage_PUC]
AS
    /**********************************************************************************
	**		Name:	dbo.PUC
	**		Desc:	A view to union all source system's PUC data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's PUC data
	**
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
    FROM    ( SELECT    d.PUC_mapping_key ,
                        lTypeOfOccupancyKey AS external_key ,
                        lTypeOfOccupancyKey AS row_key ,
                        CAST(sOccupancyCode AS VARCHAR(10)) AS PUC_code ,
                        CAST(sDescription AS VARCHAR(100)) AS PUC_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfOccupancy
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.PUCs d ON CAST(sOccupancyCode AS VARCHAR(10)) = d.PUC_code
                                                           AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


