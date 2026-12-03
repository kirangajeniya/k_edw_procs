
CREATE VIEW cognos.stage_att_UW 
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			FirstName as UW_FIRST_NM,
	        LastName as UW_LAST_NM,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name COLLATE SQL_Latin1_General_CP1_CI_AS
															 + CAST(ISNULL(FirstName COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(LastName COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.UW_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						CAST(ISNULL(s.FirstName COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))as FirstName,
						CAST(ISNULL(s.LastName COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255)) as LastName
              FROM      AW_STG.kalido.ATT_UW s
                        LEFT JOIN EDW_PREPROD.cognos.att_UW tt ON s.be_cd  = tt.UW_CD                                        
            ) source_data  
    

