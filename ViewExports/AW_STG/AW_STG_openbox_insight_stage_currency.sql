
CREATE VIEW openbox_insight.[stage_currency]
AS
    SELECT  ISNULL(currency_mapping_key, row_number() OVER ( ORDER BY row_key )) AS currency_mapping_key ,
            external_key ,
            currency_code ,
            currency_name ,
            iso.iso_currency_key ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( currency_code
                                                              + currency_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT  DISTINCT
                        cur.currency_mapping_key ,
                        lCurrencyKey AS external_key ,
                        SCCY AS row_key ,
                        CAST(SCCY AS VARCHAR(10)) AS currency_code ,
                        CAST(SDESCRIPTION AS VARCHAR(100)) AS currency_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.Currency
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.currencies cur ON SCCY = cur.currency_code
                                                              AND cur.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data
            LEFT JOIN INSIGHT.mdm.iso_currencies iso ON source_data.currency_code = iso.iso_currency_code


