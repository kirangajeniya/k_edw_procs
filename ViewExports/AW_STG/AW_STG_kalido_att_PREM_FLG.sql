
CREATE VIEW kalido.att_PREM_FLG
AS

    SELECT  PremiumFlagCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PremiumFlagName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.genius.PremiumFlag; 
    

