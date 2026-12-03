
CREATE VIEW [openbox_insight].[stage_party_role]
AS
    SELECT  ISNULL(party_role_key, row_number() OVER ( ORDER BY row_key )) AS party_role_key ,
            external_key ,
            party_role_code ,
            party_role_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( party_role_code
                                                              + party_role_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.party_role_key ,
                        r.external_key ,
                        r.row_key ,
                        r.party_role_code ,
                        r.party_role_name ,
                        s.source_key ,
                        s.source_name
              FROM      ( SELECT    lTypeOfRoleKey AS external_key ,
                                    lTypeOfRoleKey AS row_key ,
                                    CAST(sRoleCode AS VARCHAR(10)) AS party_role_code ,
                                    CAST(sRole AS VARCHAR(100)) AS party_role_name
FROM    AW_SRC.openbox_insight.TypeOfRole
                           ) AS r
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.party_roles tt ON r.party_role_code = tt.party_role_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    

