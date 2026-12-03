
CREATE VIEW kalido.att_ALLOC_SESS_STS
AS

    SELECT  ALLOC_SESS_STS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            ALLOC_SESS_STS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AllocationSessionStatus; 
    

