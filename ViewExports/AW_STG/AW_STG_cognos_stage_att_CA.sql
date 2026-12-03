
CREATE VIEW cognos.stage_att_CA
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			CA_LGL_NM,
			CA_ADDR_NM,
			CA_ADDR,
			CA_ADDR_LINE1,
			CA_ADDR_LINE2,
			CA_ADDR_LINE3,
			CA_ADDR_LINE4,
			CA_ADDR_LINE5,
			CA_D_AND_B,
			CA_DOM_RGN_CD,
			CA_DOM_RGN_NM,
			CA_DOM_CTRY_CD,
			CA_DOM_CTRY_NM,
			CA_DOM_ST_CD,
			CA_DOM_ST_NM,
			CA_POSTAL_CD,
			CA_FORTUNE_500,
			CA_NAIC,
			CA_MKT_CAP,
			CA_ANN_REV,
			CA_PHONE_NBR,
			CA_FAX_NBR,
			CA_SIC_CD,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(CA_LGL_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_LINE1,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_LINE2,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_LINE3,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_LINE4,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ADDR_LINE5,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_D_AND_B,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_RGN_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_RGN_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_CTRY_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_CTRY_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_ST_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_DOM_ST_NM,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_POSTAL_CD,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_FORTUNE_500,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_NAIC,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_MKT_CAP,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_ANN_REV,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_PHONE_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_FAX_NBR,0) AS VARCHAR(255))
															   + CAST(ISNULL(CA_SIC_CD,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.CA_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.CA_LGL_NM,
						s.CA_ADDR_NM,
						s.CA_ADDR,
						s.CA_ADDR_LINE1,
						s.CA_ADDR_LINE2,
						s.CA_ADDR_LINE3,
						s.CA_ADDR_LINE4,
						s.CA_ADDR_LINE5,
						s.CA_D_AND_B,
						s.CA_DOM_RGN_CD,
						s.CA_DOM_RGN_NM,
						s.CA_DOM_CTRY_CD,
						s.CA_DOM_CTRY_NM,
						s.CA_DOM_ST_CD,
						s.CA_DOM_ST_NM,
						s.CA_POSTAL_CD,
						s.CA_FORTUNE_500,
						s.CA_NAIC,
						s.CA_MKT_CAP,
						s.CA_ANN_REV,
						s.CA_PHONE_NBR,
						s.CA_FAX_NBR,
						s.CA_SIC_CD 
              FROM      AW_STG.kalido.ATT_CA s
                        LEFT JOIN EDW_PREPROD.cognos.att_CA tt ON s.be_cd  = tt.CA_CD AND tt.end_date = '9999-12-31'                                       
            ) source_data  
    

