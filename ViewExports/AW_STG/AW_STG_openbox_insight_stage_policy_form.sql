
CREATE VIEW openbox_insight.[stage_policy_form]
AS
    SELECT  ISNULL(policy_form_mapping_key, row_number() OVER ( ORDER BY row_key )) AS policy_form_mapping_key ,
            external_key ,
            policy_form_code ,
            policy_form_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( policy_form_code
                                                              + policy_form_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.policy_form_mapping_key ,
                        lTypeOfPeriodKey AS external_key ,
                        lTypeOfPeriodKey AS row_key ,
                        CAST(scode AS VARCHAR(10)) AS policy_form_code ,
                        CAST(STYPEOFPERIOD AS VARCHAR(100)) AS policy_form_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeofPeriod
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_forms d ON CAST(scode AS VARCHAR(10)) = d.policy_form_code
                                                           AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


