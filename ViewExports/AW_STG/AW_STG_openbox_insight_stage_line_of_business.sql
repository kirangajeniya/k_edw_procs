
CREATE VIEW [openbox_insight].[stage_line_of_business]
AS
    SELECT  ISNULL(line_of_business_mapping_key,
                   row_number() OVER ( ORDER BY row_key )) AS line_of_business_mapping_key ,
            external_key ,
            line_of_business_code ,
            line_of_business_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( line_of_business_code
                                                              + line_of_business_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    lob.line_of_business_mapping_key ,
                        lTypeOfSectionKey AS external_key ,
                        lTypeOfSectionKey AS row_key ,
                        CAST(sCode AS VARCHAR(10)) AS line_of_business_code ,
                        CAST(sTypeOfSection AS VARCHAR(100)) AS line_of_business_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfSection
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.line_of_business lob ON lTypeOfSectionKey = lob.external_key
                                                              AND lob.source_key = s.source_key
              WHERE     ISNUMERIC(sCode) = 0 --NRWHY 
                        AND s.source_name = 'OPENBOX'
            ) source_data  
    


