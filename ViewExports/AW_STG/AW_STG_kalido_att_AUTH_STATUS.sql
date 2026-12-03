
CREATE VIEW kalido.att_AUTH_STATUS
AS

    SELECT  AUTH_STATUS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_STATUS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.AuthorisationStatus; 
    

