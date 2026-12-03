
CREATE VIEW cognos.stage_att_RSC
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd,
            be_name,
			RSC_LEGAL_NM,
		    RSC_ADDR_NM,
		    RSC_ADDR,
		    RSC_POSTAL_CD,
		    RSC__FORTUNE_500,
		    RSC_MKT_CAP,
		    RSC_ANN_REV,
		    RSC_D_AND_B,
		    RSC_PHONE_NBR,
		    RSC_FAX_NBR,
		    RSC_TICKER,
		    RSC_AM_BEST,
		    RSC_REG,
		    RSC_OTRY,
		    RSC_ST,
		    RSC_NAIC,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name COLLATE SQL_Latin1_General_CP1_CI_AS
															 + CAST(ISNULL(RSC_LEGAL_NM COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_ADDR_NM COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_ADDR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_POSTAL_CD COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC__FORTUNE_500 COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_MKT_CAP COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_ANN_REV COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_D_AND_B COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_PHONE_NBR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_FAX_NBR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_TICKER COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_AM_BEST COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_REG COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_OTRY COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_ST COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(RSC_NAIC COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.RSC_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						CAST(ISNULL(s.RSC_LEGAL_NM COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))as RSC_LEGAL_NM,
						CAST(ISNULL(s.RSC_ADDR_NM COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_ADDR_NM,
						CAST(ISNULL(s.RSC_ADDR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_ADDR,
						CAST(ISNULL(s.RSC_POSTAL_CD COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_POSTAL_CD,
						CAST(ISNULL(s.RSC__FORTUNE_500 COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC__FORTUNE_500,
						CAST(ISNULL(s.RSC_MKT_CAP COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_MKT_CAP,
						CAST(ISNULL(s.RSC_ANN_REV COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_ANN_REV,
						CAST(ISNULL(s.RSC_D_AND_B COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_D_AND_B,
						CAST(ISNULL(s.RSC_PHONE_NBR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_PHONE_NBR,
						CAST(ISNULL(s.RSC_FAX_NBR COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_FAX_NBR,
						CAST(ISNULL(s.RSC_TICKER COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_TICKER,
						CAST(ISNULL(s.RSC_AM_BEST COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_AM_BEST,
						CAST(ISNULL(s.RSC_REG COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_REG,
						CAST(ISNULL(s.RSC_OTRY COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_OTRY,
						CAST(ISNULL(s.RSC_ST COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_ST,
						CAST(ISNULL(s.RSC_NAIC COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as RSC_NAIC
						 
              FROM      AW_STG.kalido.ATT_RSC s
                        LEFT JOIN EDW_PREPROD.cognos.att_RSC tt ON s.be_cd  = tt.RSC_CD                                        
            ) source_data  
    

