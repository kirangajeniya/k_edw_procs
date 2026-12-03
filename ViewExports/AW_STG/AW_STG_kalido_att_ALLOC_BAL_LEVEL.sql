
CREATE VIEW kalido.att_ALLOC_BAL_LEVEL
AS

    SELECT  AllocBalLevel_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AllocBalLevel_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AllocBalLevel; 
    

