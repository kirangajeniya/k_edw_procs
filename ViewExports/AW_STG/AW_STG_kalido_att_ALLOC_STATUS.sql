
CREATE VIEW kalido.att_ALLOC_STATUS
AS

    SELECT  ALLOC_STATUS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            ALLOC_STATUS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AllocationStatus; 
    

