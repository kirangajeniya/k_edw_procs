
CREATE VIEW kalido.att_INTGRTD_OCC
AS

    SELECT  INTGRTD_OCC_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            INTGRTD_OCC_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimIntegratedOccurrence; 
    

