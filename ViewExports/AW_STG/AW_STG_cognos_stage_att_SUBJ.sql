
CREATE VIEW cognos.stage_att_SUBJ
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			SUBJ_SEQ,
			SUBJ_TXT,	
			SUBJ_DUE_DT,	
			SUBJ_ASSGND_TO,	
			SUBJ_ENTRY_DT,	
			SUBJ_ENTRY_TYP_CD,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name COLLATE SQL_Latin1_General_CP1_CI_AS
															  + CAST(ISNULL(SUBJ_SEQ COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUBJ_TXT COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUBJ_DUE_DT COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUBJ_ASSGND_TO COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUBJ_ENTRY_DT COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															  + CAST(ISNULL(SUBJ_ENTRY_TYP_CD COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.SUBJ_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
						CAST(s.SUBJ_SEQ AS VARCHAR(50)) AS SUBJ_SEQ,
						CAST(s.SUBJ_TXT	 AS VARCHAR(50)) AS SUBJ_TXT,
						CAST(s.SUBJ_DUE_DT	 AS VARCHAR(50)) AS SUBJ_DUE_DT,
						CAST(s.SUBJ_ASSGND_TO	 AS VARCHAR(50)) AS SUBJ_ASSGND_TO,
						CAST(s.SUBJ_ENTRY_DT AS VARCHAR(50)) AS SUBJ_ENTRY_DT,	
						CAST(s.SUBJ_ENTRY_TYP_CD AS VARCHAR(50)) AS SUBJ_ENTRY_TYP_CD
              FROM      AW_STG.kalido.ATT_SUBJ s
                        LEFT JOIN EDW_PREPROD.cognos.att_SUBJ tt ON s.be_cd  = tt.SUBJ_CD                                        
            ) source_data  
    

