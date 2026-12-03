
CREATE VIEW cognos.stage_att_ORIG_BRKR
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			ORIG_BRKR_ADDR_1,
		    ORIG_BRKR_ADDR_2,
		    ORIG_BRKR_CITY,
		    ORIG_BRKR_CTRY,
		    ORIG_BRKR_POSTAL_CD,
		    ORIG_BRKR_PHONE_NBR,
		    ORIG_BRKR_FAX_NBR,
		    ORIG_BRKR_RPII_FLG,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															  + CAST(ISNULL(ORIG_BRKR_ADDR_1,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_ADDR_2,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_CITY,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_CTRY,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_POSTAL_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_PHONE_NBR,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_FAX_NBR,0) AS VARCHAR(255))
															  + CAST(ISNULL(ORIG_BRKR_RPII_FLG,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.ORIG_BRKR_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
						s.ORIG_BRKR_ADDR_1,
					    s.ORIG_BRKR_ADDR_2,
					    s.ORIG_BRKR_CITY,
					    s.ORIG_BRKR_CTRY,
					    s.ORIG_BRKR_POSTAL_CD,
					    s.ORIG_BRKR_PHONE_NBR,
					    s.ORIG_BRKR_FAX_NBR,
					    s.ORIG_BRKR_RPII_FLG
	FROM      AW_STG.kalido.ATT_ORIG_BRKR s
                        LEFT JOIN EDW_PREPROD.cognos.att_ORIG_BRKR tt ON s.be_cd  = tt.ORIG_BRKR_CD                                        
            ) source_data  
    

