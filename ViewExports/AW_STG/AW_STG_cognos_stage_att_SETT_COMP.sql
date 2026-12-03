
CREATE VIEW cognos.stage_att_SETT_COMP
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			SETT_LEGAL_NM , 
		    SETT_ADDR_NM , 
		    SETT_ADDR , 
		    SETT_POSTAL_CD , 
		    SETT_FORTUNE_500 ,  
		    SETT_MKT_CAP , 
		    SETT_ANN_REV , 
		    SETT_D_AND_B ,  
		    SETT_PHONE_NBR ,  
		    SETT_FAX_NBR , 
		    SETT_TICKER , 
		    SETT_AM_BEST , 
		    SETT_REG , 
		    SETT_CTRY , 
		    SETT_ST,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(SETT_LEGAL_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_ADDR_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_ADDR,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_POSTAL_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_FORTUNE_500,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_MKT_CAP,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_ANN_REV,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_D_AND_B,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_PHONE_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_FAX_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_TICKER,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_AM_BEST,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_REG,0) AS VARCHAR(255))
															   + CAST(ISNULL(SETT_CTRY,0) AS VARCHAR(255)) 
															   + CAST(ISNULL(SETT_ST,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.SETT_COMP_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
						s.SETT_LEGAL_NM , 
						s.SETT_ADDR_NM , 
						s.SETT_ADDR , 
						s.SETT_POSTAL_CD , 
						s.SETT_FORTUNE_500 , 
						s.SETT_MKT_CAP , 
						s.SETT_ANN_REV , 
						s.SETT_D_AND_B ,  
						s.SETT_PHONE_NBR ,  
						s.SETT_FAX_NBR , 
						s.SETT_TICKER , 
						s.SETT_AM_BEST , 
						s.SETT_REG , 
						s.SETT_CTRY , 
						s.SETT_ST
              FROM      AW_STG.kalido.ATT_SETT_COMP s
                        LEFT JOIN EDW_PREPROD.cognos.att_SETT_COMP tt ON s.be_cd  = tt.SETT_COMP_CD                                     
            ) source_data  
    

