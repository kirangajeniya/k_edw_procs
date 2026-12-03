
CREATE VIEW kalido.att_NEW_RENEW
AS

    SELECT  NewRenewalCode COLLATE DATABASE_DEFAULT AS be_cd ,
            NewRenewalName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.NewRenewal; 
    

