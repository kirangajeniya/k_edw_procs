
CREATE VIEW kalido.att_alloc_mthd
AS

    SELECT  ALLOC_MTHD_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            ALLOC_MTHD_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AllocationMethod; 
    

