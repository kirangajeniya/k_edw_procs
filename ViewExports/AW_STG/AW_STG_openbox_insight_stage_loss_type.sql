
CREATE VIEW [openbox_insight].[stage_loss_type]
AS
    /**********************************************************************************
	**		Name:	dbo.loss_type
	**		Desc:	A view to union all source system's loss_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's loss_type data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(loss_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS loss_type_mapping_key ,
            external_key ,
            loss_type_code ,
            loss_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( loss_type_code
                                                              + loss_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.loss_type_mapping_key ,
                        LTYPEOFLOSSKEY AS external_key ,
                        LTYPEOFLOSSKEY AS row_key ,
                        CAST(LTYPEOFLOSSKEY AS VARCHAR(10)) AS loss_type_code ,
                        CAST(STYPEOFLOSS AS VARCHAR(100)) AS loss_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfLoss
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.loss_types tt ON CAST(LTYPEOFLOSSKEY AS VARCHAR(10)) = tt.loss_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data
    


