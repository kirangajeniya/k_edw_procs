
CREATE VIEW cognos.stage_att_Narrative
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			NarrativeGroupCode,
			NarrativeFileTypeCode,
			NarrativeFileType,
			DocumentPath,
			Narrative_Text,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name COLLATE SQL_Latin1_General_CP1_CI_AS
															 + CAST(ISNULL(NarrativeGroupCode COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(NarrativeFileTypeCode COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(NarrativeFileType COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(DocumentPath COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(255))
															 + CAST(ISNULL(Narrative_Text COLLATE SQL_Latin1_General_CP1_CI_AS,0) AS VARCHAR(max))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.Narrative_Code AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
					    CAST(s.NarrativeGroupCode AS VARCHAR(255)) AS NarrativeGroupCode,
					    CAST(s.NarrativeFileTypeCode AS VARCHAR(255)) AS NarrativeFileTypeCode,
					    CAST(s.NarrativeFileType AS VARCHAR(255)) AS NarrativeFileType,
					    CAST(s.DocumentPath AS VARCHAR(255)) AS DocumentPath,
					    CAST(s.Narrative_Text AS VARCHAR(max)) AS Narrative_Text
              FROM      AW_STG.kalido.ATT_Narrative s                                     
                        LEFT JOIN EDW_PREPROD.cognos.att_Narrative tt ON s.be_cd  = tt.Narrative_Code                                        
            ) source_data  
    

