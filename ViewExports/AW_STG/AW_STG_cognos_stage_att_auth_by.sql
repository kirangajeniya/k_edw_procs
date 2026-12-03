
CREATE VIEW cognos.stage_att_auth_by
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            ISNULL(be_name,'') AS be_name,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( ISNULL(be_name,'') )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.authorized_by_code AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name 
              FROM      AW_STG.kalido.ATT_auth_by s
                        LEFT JOIN EDW_PREPROD.cognos.att_auth_by tt ON s.be_cd  = tt.authorized_by_code                                        
            ) source_data  
    

