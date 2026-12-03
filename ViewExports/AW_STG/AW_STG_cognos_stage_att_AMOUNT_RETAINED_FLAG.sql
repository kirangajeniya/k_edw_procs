
CREATE VIEW cognos.stage_att_AMOUNT_RETAINED_FLAG
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			AMTRETAINEDCODE,
			AMTRETAINEDNAME,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															  + CAST(ISNULL(AMTRETAINEDCODE,0) AS VARCHAR(255))
															  + CAST(ISNULL(AMTRETAINEDNAME,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.AMOUNT_RETAINED_FLAG_CODE AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.AMTRETAINEDCODE,
						s.AMTRETAINEDNAME 
              FROM      AW_STG.kalido.ATT_AMOUNT_RETAINED_FLAG s
                        LEFT JOIN EDW_PREPROD.cognos.att_AMOUNT_RETAINED_FLAG tt ON s.be_cd  = tt.AMOUNT_RETAINED_FLAG_CODE                                        
            ) source_data  
    

