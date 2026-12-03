
CREATE VIEW kalido.att_NYFTZ
AS

    SELECT  ltrim(rtrim(NYFTZ)) COLLATE DATABASE_DEFAULT AS be_cd ,
            ltrim(rtrim(NYFTZ_Desc)) COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.NYFTZ
    
    UNION

    SELECT  nyftzCode COLLATE DATABASE_DEFAULT AS be_cd ,
            nyftzDesc COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.nyftz
    

