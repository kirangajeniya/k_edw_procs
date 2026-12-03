
CREATE VIEW cognos.stage_att_PAYEE
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			PAYEE_LEGEL_NM,
			PAYEE_ADDR_NM,
			PAYEE_ADDR,
			PAYEE_ADDR_LN_1,
			PAYEE_ADDR_LN_2,
			PAYEE_ADDR_LN_3,
			PAYEE_ADDR_LN_4,
			PAYEE_ADDR_LN_5,
			PAYEE_REG,
			PAYEE_CTRY,
			PAYEE_ST,
			PAYEE_POST_CD,
			PAYEE_FORT_500,
			PAYEE_NAIC,
			PAYEE_MKT_CAP,
			PAYEE_ANN_REV,
			PAYEE_D_AND_B,
			PAYEE_PHONE_NBR,
			PAYEE_FAX_NBR,
			PAYEE_SIC_CD,
			PAYEE_TICKER,
			PAYEE_AM_BEST_RATING,			            
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															    + CAST(ISNULL(PAYEE_LEGEL_NM,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_NM,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_LN_1,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_LN_2,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_LN_3,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_LN_4,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ADDR_LN_5,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_REG,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_CTRY,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ST,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_POST_CD,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_FORT_500,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_NAIC,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_MKT_CAP,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_ANN_REV,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_D_AND_B,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_PHONE_NBR,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_FAX_NBR,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_SIC_CD,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_TICKER,0) AS VARCHAR(255))
																+ CAST(ISNULL(PAYEE_AM_BEST_RATING,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.PAYEE_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
                        s.PAYEE_LEGEL_NM,
						s.PAYEE_ADDR_NM,
						s.PAYEE_ADDR,
						s.PAYEE_ADDR_LN_1,
						s.PAYEE_ADDR_LN_2,
						s.PAYEE_ADDR_LN_3,
						s.PAYEE_ADDR_LN_4,
						s.PAYEE_ADDR_LN_5,
						s.PAYEE_REG,
						s.PAYEE_CTRY,
						s.PAYEE_ST,
						s.PAYEE_POST_CD,
						s.PAYEE_FORT_500,
						s.PAYEE_NAIC,
						s.PAYEE_MKT_CAP,
						s.PAYEE_ANN_REV,
						s.PAYEE_D_AND_B,
						s.PAYEE_PHONE_NBR,
						s.PAYEE_FAX_NBR,
						s.PAYEE_SIC_CD,
						s.PAYEE_TICKER,
						s.PAYEE_AM_BEST_RATING
              FROM      AW_STG.kalido.ATT_PAYEE s
                        LEFT JOIN EDW_PREPROD.cognos.att_PAYEE tt ON s.be_cd  = tt.PAYEE_CD                                        
            ) source_data  
    

