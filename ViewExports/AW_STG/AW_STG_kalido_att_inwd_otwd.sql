
CREATE VIEW kalido.att_inwd_otwd
AS

    SELECT  InwardOutwardCode COLLATE DATABASE_DEFAULT AS be_cd ,
            InwardOutwardName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.InwardOutward; 
    

