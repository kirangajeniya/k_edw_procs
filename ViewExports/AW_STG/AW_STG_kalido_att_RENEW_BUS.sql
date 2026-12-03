
CREATE VIEW kalido.att_RENEW_BUS
AS

    SELECT  RENEW_BUS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            RENEW_BUS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Renewal_Business; 
    

