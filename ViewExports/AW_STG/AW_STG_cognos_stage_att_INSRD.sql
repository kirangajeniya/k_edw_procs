
CREATE VIEW cognos.stage_att_INSRD
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			INSRD_REG, 
			INSRD_CTRY, 
			INSRD_ST,
			INSRD_NAIC,
			INSRD_LEGAL_NM, 
			INSRD_ADDR_NM,
			INSRD_ADDR, 
			INSRED_POSTAL_CD, 
			INSRD_FORTUNE_500, 
			INSRD_MKT_CAP, 
			INSRD_ANN_REV, 
			INSRD_D_AND_B, 
			INSRD_PHONE_NBR, 
			INSRD_FAX_NBR, 
			INSRD_TICKER, 
			INSRD_AM_BEST,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(INSRD_REG,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_CTRY,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_ST,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_NAIC,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_LEGAL_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_ADDR_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_ADDR,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRED_POSTAL_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_FORTUNE_500,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_MKT_CAP,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_ANN_REV,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_D_AND_B,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_PHONE_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_FAX_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_TICKER,0) AS VARCHAR(255))
															   + CAST(ISNULL(INSRD_AM_BEST,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.INSRD_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
						s.INSRD_REG, 
						s.INSRD_CTRY, 
						s.INSRD_ST,
						s.INSRD_NAIC,
						s.INSRD_LEGAL_NM, 
						s.INSRD_ADDR_NM,
						s.INSRD_ADDR, 
						s.INSRED_POSTAL_CD, 
						s.INSRD_FORTUNE_500, 
						s.INSRD_MKT_CAP, 
						s.INSRD_ANN_REV, 
						s.INSRD_D_AND_B, 
						s.INSRD_PHONE_NBR, 
						s.INSRD_FAX_NBR, 
						s.INSRD_TICKER, 
						s.INSRD_AM_BEST
              FROM      AW_STG.kalido.ATT_INSRD s
                        LEFT JOIN EDW_PREPROD.cognos.att_INSRD tt ON s.be_cd  = tt.INSRD_CD     
						AND tt.end_date = '9999-12-31'                                   
            ) source_data  
    

