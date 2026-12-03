
CREATE VIEW kalido.att_CONST
AS

    SELECT  CONST_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CONST_Name COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Construction; 
    

