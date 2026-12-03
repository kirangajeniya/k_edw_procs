
CREATE VIEW openbox_insight.[stage_filcode_2]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_filcode_2
	**		Desc:	A view to union all source system's filcode_2 data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's filcode_2 data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(filcode_2_mapping_key, row_number() OVER ( ORDER BY row_key )) AS filcode_2_mapping_key ,
            external_key ,
            filcode_2_code ,
            filcode_2_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( filcode_2_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.filcode_2_mapping_key ,
                        lTypeOfFILCode2Key AS external_key ,
                        lTypeOfFILCode2Key AS row_key ,
                        CAST(sCode AS CHAR(2)) AS filcode_2_code ,
                        CAST(sFILCode2 AS VARCHAR(100)) AS filcode_2_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfFILCode2 
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.filcodes_2 d ON CAST(sCode AS VARCHAR(10)) = d.filcode_2_code
                                                             AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX' 
            ) source_data  
    


