
CREATE VIEW kalido.att_JRNL
AS

    SELECT  JournalTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            JournalTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.JournalType; 
    

