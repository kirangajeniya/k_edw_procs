
CREATE VIEW tirs_insight.stage_policy_status
AS

    SELECT  ISNULL(policy_status_mapping_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_status_mapping_key ,
            external_key ,
            status_code ,
            status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( status_code
                                                              + status_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    ps.policy_status_mapping_key ,
                        NULL AS external_key ,
                        ts.status_flag AS row_key ,
                        CAST(ts.status_flag AS VARCHAR(10)) AS status_code ,
                        CAST(ts.status_text AS VARCHAR(100)) AS status_name ,
                        s.source_key
              FROM      (SELECT  DISTINCT  CASE status_flg
                      WHEN 'A' THEN 'Active'
                      WHEN 'C' THEN 'Cancelled'
                      ELSE 'Temporary'
                    END AS status_text, CASE status_flg
                      WHEN 'A' THEN status_flg
                      WHEN 'C' THEN status_flg
                      ELSE 'T'
                    END AS status_flag
          FROM      AW_SRC.tirs_insight.trty_master) AS ts
                        CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT..sources WHERE source_name = 'TIRS') AS s
                        LEFT JOIN INSIGHT.mapping.policy_statuses ps ON ts.status_flag = ps.status_code
                                                              AND ps.source_key = s.source_key
              
            ) source_data 
    


