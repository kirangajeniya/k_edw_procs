
CREATE VIEW cognos.stage_att_risk_loc_reg
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.risk_loc_reg_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name 
              FROM      AW_STG.kalido.ATT_risk_loc_reg s
                        LEFT JOIN EDW_PREPROD.cognos.att_risk_loc_reg tt ON s.be_cd  = tt.risk_loc_reg_CD                                        
            ) source_data  
    

