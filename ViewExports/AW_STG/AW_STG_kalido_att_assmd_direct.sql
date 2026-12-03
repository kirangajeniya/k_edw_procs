
CREATE VIEW kalido.att_assmd_direct
AS

    SELECT  ASSMD_DIRECT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            ASSMD_DIRECT_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Assumed_Direct; 
    

