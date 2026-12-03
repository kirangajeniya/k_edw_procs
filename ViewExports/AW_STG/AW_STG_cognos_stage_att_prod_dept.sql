
CREATE VIEW cognos.stage_att_prod_dept
AS
    SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
            LOWER(CONVERT(VARCHAR(32),HASHBYTES('sha1',
                                                             ( ISNULL(be_name,'') )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT
                        tt.be_id AS be_id ,
                        tt.prod_dept_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name
              FROM      AW_STG.kalido.att_prod_dept s
                        LEFT JOIN EDW_PREPROD.cognos.att_prod_dept tt ON s.be_cd = tt.prod_dept_cd
            ) source_data;  
    

