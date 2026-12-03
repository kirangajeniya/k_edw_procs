
CREATE  VIEW tirs_insight.[stage_currency] AS
SELECT  
        ISNULL(currency_mapping_key, row_number() OVER ( ORDER BY row_key )) AS currency_mapping_key ,
        external_key ,
        currency_code ,
        currency_name ,        
        iso_currency_key ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1',( currency_code + currency_name ))
        ),3, 32) AS hash_value
    FROM ( 
        SELECT DISTINCT
            cur.currency_mapping_key ,
            NULL AS external_key ,
            c.curr_cd AS row_key ,
            c.curr_cd AS currency_code ,
            c.curr_nm as currency_name ,
            NULL AS iso_currency_key ,
            s.source_key
        FROM      
            AW_SRC.tirs_insight.xrf_curr_cds c
        CROSS JOIN 
            INSIGHT.dbo.sources s
        --LEFT JOIN 
        --    INSIGHT.dbo.iso_currencies iso 
        --        ON c.curr_iso_cd = iso.iso_currency_code
        LEFT JOIN
            INSIGHT.mapping.currencies cur 
                ON c.curr_cd = cur.currency_code
                AND cur.source_key = s.source_key
        WHERE     
            s.source_name = 'TIRS'
            AND c.curr_iso_cd NOT IN (
                SELECT currency_iso_code FROM AW_STG.tirs_insight.stage_currency_exclusions WHERE currency_iso_code is NOT NULL
            )
            AND c.curr_nm NOT IN (
                SELECT currency_name FROM AW_STG.tirs_insight.stage_currency_exclusions WHERE currency_name is NOT NULL
            )
            
    ) source_data

