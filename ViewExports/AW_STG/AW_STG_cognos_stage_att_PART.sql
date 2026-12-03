
CREATE VIEW cognos.stage_att_PART
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			PART_LEGAL_NM ,
		    PART_ADDR_NM ,
		    PART_ADDR , 
		    PART_POSTAL_CD ,
		    PART_FORTUNE_500 , 
		    PART_MKT_CAP ,
		    PART_ANN_REV , 
		    PART_D_AND_B , 
		    PART_PHONE_NER ,
		    PARTT_FAX_NBR ,
		    PART_TICKER ,
		    PART_AM_BEST ,
		    PART_REG ,
		    PART_CTRY ,
		    PART_ST ,
		    PART_NAIC,
			LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(PART_LEGAL_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_ADDR_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_ADDR,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_POSTAL_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_FORTUNE_500,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_MKT_CAP,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_ANN_REV,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_D_AND_B,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_PHONE_NER,0) AS VARCHAR(255))
															   + CAST(ISNULL(PARTT_FAX_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_TICKER,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_AM_BEST,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_REG,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_CTRY,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_ST,0) AS VARCHAR(255))
															   + CAST(ISNULL(PART_NAIC,0) AS VARCHAR(255))  )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.PART_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.PART_LEGAL_NM, 
						s.PART_ADDR_NM,
						s.PART_ADDR, 
						s.PART_POSTAL_CD, 
						s.PART_FORTUNE_500, 
						s.PART_MKT_CAP, 
						s.PART_ANN_REV, 
						s.PART_D_AND_B, 
						s.PART_PHONE_NER, 
						s.PARTT_FAX_NBR, 
						s.PART_TICKER, 
						s.PART_AM_BEST,
						s.PART_REG, 
						s.PART_CTRY, 
						s.PART_ST, 
						s.PART_NAIC
              FROM      AW_STG.kalido.ATT_PART s
                        LEFT JOIN EDW_PREPROD.cognos.att_PART tt ON s.be_cd  = tt.PART_CD                                        
            ) source_data  
    

