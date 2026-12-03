
CREATE VIEW cognos.stage_att_plcy_sect
AS
    SELECT  ISNULL(BE_ID, ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
            BE_CD ,
            BE_NAME ,
			SECT_STAT,
            SECT_TYPE,
			SECT_ST_DT,
			mstr_plcy_cd,
            CONVERT(NVARCHAR(32),SUBSTRING(HASHBYTES('SHA1', 
                                            be_name
                                            + CAST(ISNULL(SECT_STAT,  0) AS VARCHAR(255))
                                            + CAST(ISNULL(SECT_TYPE,  0) AS VARCHAR(255))
                                            + CAST(ISNULL(mstr_plcy_cd, 0) AS VARCHAR(255))    
					                        + CAST(ISNULL(SECT_ST_DT, 0) AS VARCHAR(255)) 
                                            ),1,16),2) as hash_value,
            source_key
    FROM    ( SELECT    DISTINCT
                        tt.be_id AS BE_ID ,
                        tt.plcy_sect_cd AS row_key,
						CAST(s.SECT_CD AS VARCHAR(50)) AS BE_CD,
						CAST(s.BE_NAME AS VARCHAR(255)) AS BE_NAME,
						s.SECT_STAT,
						s.SECT_TYPE,
						s.SECT_ST_DT,
						s.PLCY_CD AS mstr_plcy_cd,
						s.source_key
              FROM      AW_STG.kalido.ATT_PLCY_SECT s
                        LEFT JOIN EDW_PREPROD.cognos.att_plcy_sect tt ON s.SECT_CD = tt.plcy_sect_cd
                                                              AND tt.end_date = '9999-12-31'
															  AND s.source_key = tt.source_key
            ) source_data;   
    

