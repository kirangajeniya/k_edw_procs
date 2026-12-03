
CREATE VIEW kalido.att_ALLOC_SRC
AS

    SELECT  ALLOC_SRC_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            ALLOC_SRC_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AllocationSource; 
    

