
CREATE VIEW kalido.att_GEO_CLASS
AS

    SELECT  GEO_CLASS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            GEO_CLASS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Geo_Classification; 
    

