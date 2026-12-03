
CREATE VIEW openbox_insight.[stage_branch]
AS
    SELECT  ISNULL(branch_mapping_key, row_number() OVER ( ORDER BY row_key )) AS branch_mapping_key ,
            external_key ,
            branch_code ,
            branch_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( branch_code
                                                              + branch_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.branch_mapping_key ,
                        br.external_key ,
                        br.row_key ,
                        br.branch_code ,
                        br.branch_name ,
                        s.source_key ,
                        s.source_name
              FROM      ( SELECT    lTypeOfOfficeKey AS external_key ,
                                    lTypeOfOfficeKey AS row_key ,
                                    CAST(sCode AS VARCHAR(10)) AS branch_code ,
                                    CAST(sTypeOfOffice AS VARCHAR(100)) AS branch_name
                          FROM      AW_SRC.openbox_insight.TypeOfOffice
                          WHERE     --NR WHY 
                                    ISNUMERIC(sCode) = 0 --To filter TIRS branches     
                        ) AS br
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.branches tt ON br.branch_code = tt.branch_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


