
CREATE VIEW cognos.stage_att_ECH
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			ECH_FIRST_NM ,
			ECH_LAST_NM ,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(ECH_FIRST_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(ECH_LAST_NM,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.ECH_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.ECH_FIRST_NM,
						s.ECH_LAST_NM 
              FROM      AW_STG.kalido.ATT_ECH s
                        LEFT JOIN EDW_PREPROD.cognos.att_ECH tt ON s.be_cd  = tt.ECH_CD AND tt.end_date = '9999-12-31'                                  
            ) source_data  
    

