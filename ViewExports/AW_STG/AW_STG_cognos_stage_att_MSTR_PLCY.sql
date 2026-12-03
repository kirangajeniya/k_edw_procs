
CREATE VIEW cognos.stage_att_MSTR_PLCY
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			Policy_Level
			--,LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
            --                                                 ( be_name COLLATE SQL_Latin1_General_CP1_CI_AS
			--												 + CAST(ISNULL(Policy_Level,0) AS VARCHAR(10))
			--												 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.MSTR_PLCY_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.Policy_Level
              FROM      AW_STG.kalido.ATT_MSTR_PLCY s
                        LEFT JOIN EDW_PREPROD.cognos.att_MSTR_PLCY tt ON s.be_cd COLLATE SQL_Latin1_General_CP1_CI_AS = tt.MSTR_PLCY_CD                                        
            ) source_data  
    

