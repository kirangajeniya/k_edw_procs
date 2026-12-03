
CREATE VIEW [openbox_insight].[stage_filcode_4]
AS
    /**********************************************************************************
	**		Name:	openbox.stage_filcode_4
	**		Desc:	A view to union all source system's filcode_4 data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's filcode_4 data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(filcode_4_mapping_key, row_number() OVER ( ORDER BY row_key )) AS filcode_4_mapping_key ,
            external_key ,
            filcode_4_code ,
            filcode_4_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( filcode_4_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.filcode_4_mapping_key ,
                        lTypeOfFILCode4Key AS external_key ,
                        lTypeOfFILCode4Key AS row_key ,
                        CAST(sFILCode4 AS CHAR(4)) AS filcode_4_code ,
                        CAST(sTypeOfFILCode4 AS VARCHAR(100)) AS filcode_4_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfFILCode4 
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.filcodes_4 d ON CAST(sFILCode4 AS VARCHAR(10)) = d.filcode_4_code
                                                             AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX' 
            ) source_data  
    


