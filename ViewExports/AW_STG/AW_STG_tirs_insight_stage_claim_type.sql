
CREATE VIEW tirs_insight.[stage_claim_type]
AS

    SELECT  
        ISNULL(claim_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_type_mapping_key ,
        external_key ,
        source_key ,
        claim_type_code ,
        claim_type_description ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', 
                ISNULL(claim_type_code, '') +
                ISNULL(claim_type_description, '') 
            )), 3, 32) AS hash_value
    FROM ( 
        SELECT
            ch.claim_type_mapping_key,
            NULL as external_key,
            claim_type_code as row_key,
            s.source_key,
            CAST(e.claim_type_cd as VARCHAR(10)) as claim_type_code,
            e.desc_txt AS claim_type_description          
        FROM 
            AW_SRC.tirs_insight.xrf_claim_type_cds e
        CROSS JOIN 
            (SELECT TOP 1 source_key FROM INSIGHT.dbo.sources WHERE     
            source_name = 'TIRS' ) AS s
        LEFT JOIN 
            INSIGHT.mapping.claim_types ch
                ON ch.claim_type_code = e.claim_type_cd
                AND ch.source_key = s.source_key
        
    ) source_data  
    


