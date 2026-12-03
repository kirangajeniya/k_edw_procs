
CREATE VIEW openbox_insight.[stage_policy_term]
AS
    SELECT  ISNULL(policy_term_mapping_key, row_number() OVER ( ORDER BY row_key )) AS policy_term_mapping_key ,
            external_key ,
            policy_term_code ,
            policy_term_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( policy_term_code
                                                              + policy_term_name ))),
                      3, 32) AS hash_value
    FROM    ( 
    SELECT    d.policy_term_mapping_key ,
			  f.policy_term_code AS external_key,
			  f.policy_term_code AS row_key,
			  f.policy_term_code , 
			  f.policy_term_name ,
			  s.source_key
			  FROM (
    SELECT DISTINCT
            CAST(DATEDIFF(MONTH, dtPeriodFrom, dtPeriodTo) AS varchar(3)) AS policy_term_code ,
            CAST(DATEDIFF(MONTH, dtPeriodFrom, dtPeriodTo) AS VARCHAR(20))
            + ' Months' AS policy_term_name
    FROM    AW_SRC.openbox_insight.Policy
    UNION
    SELECT DISTINCT
            CAST(DATEDIFF(MONTH, r3_d_periodfr, r3_d_periodTo) AS varchar(3)) AS policy_term_code ,
            CAST(DATEDIFF(MONTH, r3_d_periodfr, r3_d_periodTo) AS VARCHAR(20))
            + ' Months' AS policy_term_name
    FROM    AW_SRC.openbox_insight.r3_1_contract
    
   ) AS f
                        
             
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_terms d ON f.policy_term_code = d.policy_term_code
                                                           AND d.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


