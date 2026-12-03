
CREATE VIEW [tirs_insight].[stage_underwriter]
AS

    SELECT  ISNULL(underwriter_mapping_key, row_number() OVER ( ORDER BY row_key )) AS underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                              ( underwriter_name
                                                              + ISNULL(underwriter_first_name,'NULL')
                                                              + ISNULL(underwriter_last_name,'NULL')
                                                              + to_be_known_as
                                                              + ISNULL(underwriter_code,'NULL') ))),
                          3, 32) AS hash_value
        FROM    ( SELECT    c.employee_key AS external_key ,
                            d.underwriter_mapping_key AS underwriter_mapping_key ,
                            c.employee_key AS row_key ,
                            s.source_key ,
                            dbo.TRIM(c.full_name) AS underwriter_name ,
                            dbo.TRIM(c.first_name) AS underwriter_first_name ,
                            dbo.TRIM(c.last_name) AS underwriter_last_name ,
                            dbo.TRIM(c.full_name) AS to_be_known_as ,
                            c.unix_login AS underwriter_code ,
                            NULL AS address_key
                  FROM      AW_SRC.tirs_insight.sec_users c
                            CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT..sources where source_name = 'tirs') AS s
                            LEFT JOIN INSIGHT.mapping.underwriters d ON c.employee_key = d.external_key
                                                              AND d.source_key = s.source_key
															  WHERE c.sec_uw_flg = 'Y'
                ) source_data  
    


