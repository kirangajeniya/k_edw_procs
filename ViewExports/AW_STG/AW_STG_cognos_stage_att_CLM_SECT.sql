
CREATE VIEW cognos.stage_att_CLM_SECT
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
			be_cd ,
			be_name ,
			UA_LN_TYPE,
			PART_GRP_NBR,
			MJR_PART_TYPE_CD,
			MJR_PART_TYPE,
			CLM ,
			FRST_MVMT_LST_MVD,
			SCND_MVMT_LST_MVD,
			THRD_MVMT_LST_MVD,
			AUTH_BY
      ,source_key
            ,LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															  + CAST(ISNULL(UA_LN_TYPE,0) AS VARCHAR(255))
															  + CAST(ISNULL(PART_GRP_NBR,0) AS VARCHAR(255))
															  + CAST(ISNULL(MJR_PART_TYPE_CD,0) AS VARCHAR(255))
															  + CAST(ISNULL(MJR_PART_TYPE,0) AS VARCHAR(255))
															  + CAST(ISNULL(CLM,0) AS VARCHAR(255))
															  + CAST(ISNULL(FRST_MVMT_LST_MVD,0) AS VARCHAR(255))
															  + CAST(ISNULL(SCND_MVMT_LST_MVD,0) AS VARCHAR(255))
															  + CAST(ISNULL(THRD_MVMT_LST_MVD,0) AS VARCHAR(255))
															  + CAST(ISNULL(AUTH_BY,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.CLM_SECT_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(200)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(200)) AS be_name,
						s.UA_LN_TYPE,
						s.PART_GRP_NBR,
						s.MJR_PART_TYPE_CD,
						s.MJR_PART_TYPE,
						s.CLM ,
						s.FRST_MVMT_LST_MVD,
						s.SCND_MVMT_LST_MVD,
						s.THRD_MVMT_LST_MVD,
						s.AUTH_BY			 
            ,s.source_key
              FROM      AW_STG.kalido.ATT_CLM_SECT s
                        LEFT JOIN EDW_PREPROD.cognos.att_CLM_SECT tt ON s.be_cd  = tt.CLM_SECT_CD AND tt.end_date = '9999-12-31'                                                                      
            ) source_data  
    

