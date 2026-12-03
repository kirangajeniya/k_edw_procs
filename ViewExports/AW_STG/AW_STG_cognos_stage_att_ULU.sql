
CREATE VIEW cognos.stage_att_ULU
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			ULU_FIRST_NM,
			ULU_LAST_NM,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(ULU_FIRST_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(ULU_LAST_NM,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.ULU_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.ULU_FIRST_NM,
						s.ULU_LAST_NM
              FROM      AW_STG.kalido.ATT_ULU s
                        LEFT JOIN EDW_PREPROD.cognos.att_ULU tt ON s.be_cd  = tt.ULU_CD AND tt.end_date = '9999-12-31'                                   
            ) source_data  
    

