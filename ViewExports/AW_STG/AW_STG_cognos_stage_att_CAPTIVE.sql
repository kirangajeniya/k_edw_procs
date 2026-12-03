
CREATE VIEW cognos.stage_att_CAPTIVE
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			CAPTIVE_STREET_1,
		    CAPTIVE_STREET_2,
		    CAPTIVE_CITY,
		    CAPTIVE_ST,
		    CAPTIVE_POSTAL_CD,
		    CAPTIVE_CTRY,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															 + CAST(ISNULL(CAPTIVE_STREET_1,0) AS VARCHAR(255))
															  + CAST(ISNULL(CAPTIVE_STREET_2,0) AS VARCHAR(255))
															  + CAST(ISNULL(CAPTIVE_CITY,0) AS VARCHAR(255))
															  + CAST(ISNULL(CAPTIVE_ST,0) AS VARCHAR(255))
															  + CAST(ISNULL(CAPTIVE_POSTAL_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(CAPTIVE_CTRY,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.CAPTIVE_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.CAPTIVE_STREET_1,
						s.CAPTIVE_STREET_2,
						s.CAPTIVE_CITY,
						s.CAPTIVE_ST,
						s.CAPTIVE_POSTAL_CD,
						s.CAPTIVE_CTRY 
              FROM      AW_STG.kalido.ATT_CAPTIVE s
                        LEFT JOIN EDW_PREPROD.cognos.att_CAPTIVE tt ON s.be_cd  = tt.CAPTIVE_CD                                        
            ) source_data  
    

