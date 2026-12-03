
CREATE VIEW cognos.stage_att_acct_mstr
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			ACCT_CD,
			SUB_ACCT_CD,
			MJR_AC_TYPE,
			MNR_AC_TYPE,
			ACCT_BRCH,
			ACCT_COUNTRY_CD,
			ACCT_STATE_CD,
			ACCT_ADDR,
			ACCT_ZIP,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															 + CAST(ISNULL(ACCT_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUB_ACCT_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(MJR_AC_TYPE,0) AS VARCHAR(255))
															  + CAST(ISNULL(MNR_AC_TYPE,0) AS VARCHAR(255))
															  + CAST(ISNULL(ACCT_BRCH,0) AS VARCHAR(255))
															  + CAST(ISNULL(ACCT_COUNTRY_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(ACCT_STATE_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(ACCT_ADDR,0) AS VARCHAR(255))
															  + CAST(ISNULL(ACCT_ZIP,0) AS VARCHAR(255))
															  )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.acct_mstr_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.ACCT_CD,
						s.SUB_ACCT_CD,
						s.MJR_AC_TYPE,
						s.MNR_AC_TYPE,
						s.ACCT_BRCH,
						s.ACCT_COUNTRY_CD,
						s.ACCT_STATE_CD,
						s.ACCT_ADDR,
						s.ACCT_ZIP
              FROM      AW_STG.kalido.ATT_acct_mstr s
                        LEFT JOIN EDW_PREPROD.cognos.att_acct_mstr tt ON s.be_cd  = tt.acct_mstr_CD                                        
            ) source_data  
    

