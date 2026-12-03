
CREATE VIEW openbox_insight.[stage_catastrophe_type]
AS
    SELECT  ISNULL(catastrophe_type_mapping_key,
                   row_number() OVER ( ORDER BY row_key )) AS catastrophe_type_mapping_key ,
            external_key ,
            catastrophe_type_code ,
            catastrophe_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( catastrophe_type_code
                                                              + catastrophe_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.catastrophe_type_mapping_key ,
                        lCatCodeKey AS external_key ,
                        lCatCodeKey AS row_key ,
                        CAST(sCATCode AS VARCHAR(10)) AS catastrophe_type_code ,
                        CAST(sCatastrophe AS VARCHAR(100)) AS catastrophe_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfCAT
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.catastrophe_types tt ON CAST(sCATCode AS VARCHAR(10)) = tt.catastrophe_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


