
CREATE VIEW cognos.stage_att_CLM_HNDLR
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.CLM_HNDLR_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name 
              FROM      AW_STG.kalido.ATT_CLM_HNDLR s
                        LEFT JOIN EDW_PREPROD.cognos.att_CLM_HNDLR tt ON s.be_cd  = tt.CLM_HNDLR_CD                                        
            ) source_data  
    

