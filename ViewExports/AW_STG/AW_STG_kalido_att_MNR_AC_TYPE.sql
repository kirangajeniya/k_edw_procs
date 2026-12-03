
CREATE VIEW kalido.att_MNR_AC_TYPE
AS

    SELECT  MNR_AC_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            MNR_AC_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Minor_AC_TYPE; 
    

