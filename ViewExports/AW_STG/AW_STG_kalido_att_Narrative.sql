
CREATE VIEW kalido.att_Narrative
AS

    SELECT  cast (NarrativeGroupCode AS VARCHAR(50) ) AS be_cd ,
            NarrativeFileType  COLLATE DATABASE_DEFAULT AS be_name,
			NarrativeGroupCode ,
			NarrativeFileType COLLATE DATABASE_DEFAULT AS NarrativeFileType,
			NarrativeFileTypeCode ,
			DocumentPath COLLATE DATABASE_DEFAULT AS DocumentPath,
			NarrativeText COLLATE DATABASE_DEFAULT AS Narrative_Text
    FROM    edw_staging.genius.Narrative; 
    

