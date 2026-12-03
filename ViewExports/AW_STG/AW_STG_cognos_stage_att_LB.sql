
CREATE VIEW cognos.stage_att_LB
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			LB_LGL_NM,
			LB_ADDR_NM,
			LB_ADDR,
			LB_ADDR_LINE1,
			LB_ADDR_LINE2,
			LB_ADDR_LINE3,
			LB_ADDR_LINE4,
			LB_ADDR_LINE5,
			LB_D_AND_B,
			LB_DOM_RGN_CD,
			LB_DOM_RGN_NM,
			LB_DOM_CTRY_CD,
			LB_DOM_CTRY_NM,
			LB_DOM_ST_CD,
			LB_DOM_ST_NM,
			LB_POSTAL_CD,
			LB_FORTUNE_500,
			LB_NAIC,
			LB_MKT_CAP,
			LB_ANN_REV,
			LB_PHONE_NBR,
			LB_FAX_NBR,
			LB_SIC_CD,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(LB_LGL_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_LINE1,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_LINE2,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_LINE3,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_LINE4,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ADDR_LINE5,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_D_AND_B,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_RGN_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_RGN_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_CTRY_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_CTRY_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_ST_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_DOM_ST_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_POSTAL_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_FORTUNE_500,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_NAIC,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_MKT_CAP,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_ANN_REV,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_PHONE_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_FAX_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(LB_SIC_CD,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.LB_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.LB_LGL_NM,
						s.LB_ADDR_NM,
						s.LB_ADDR,
						s.LB_ADDR_LINE1,
						s.LB_ADDR_LINE2,
						s.LB_ADDR_LINE3,
						s.LB_ADDR_LINE4,
						s.LB_ADDR_LINE5,
						s.LB_D_AND_B,
						s.LB_DOM_RGN_CD,
						s.LB_DOM_RGN_NM,
						s.LB_DOM_CTRY_CD,
						s.LB_DOM_CTRY_NM,
						s.LB_DOM_ST_CD,
						s.LB_DOM_ST_NM,
						s.LB_POSTAL_CD,
						s.LB_FORTUNE_500,
						s.LB_NAIC,
						s.LB_MKT_CAP,
						s.LB_ANN_REV,
						s.LB_PHONE_NBR,
						s.LB_FAX_NBR,
						s.LB_SIC_CD 
              FROM      AW_STG.kalido.ATT_LB s
                        LEFT JOIN EDW_PREPROD.cognos.att_LB tt ON s.be_cd  = tt.LB_CD AND tt.end_date = '9999-12-31'                                 
            ) source_data  
    

