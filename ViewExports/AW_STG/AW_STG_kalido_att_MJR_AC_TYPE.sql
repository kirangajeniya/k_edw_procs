
CREATE VIEW kalido.att_MJR_AC_TYPE
AS

    SELECT  MJR_AC_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            MJR_AC_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Major_AC_TYPE; 
    

