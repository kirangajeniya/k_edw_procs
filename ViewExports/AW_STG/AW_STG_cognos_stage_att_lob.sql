
CREATE VIEW cognos.stage_att_lob
AS

    SELECT ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
            lob_CD,
            be_name,
            LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
                                                             ( be_name
                                                              )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id ,
                        tt.lob_CD AS row_key ,
                        CAST(s.be_CD AS VARCHAR(50)) AS lob_CD ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name
              FROM      AW_STG.kalido.att_lob s
                        LEFT JOIN EDW_PREPROD.cognos.att_lob tt ON s.be_CD = tt.lob_CD AND tt.end_date = '9999-12-31'
            ) source_data  
    

