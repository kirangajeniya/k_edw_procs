
CREATE VIEW kalido.att_GROSS_RI
AS

    SELECT  GrossRICode COLLATE DATABASE_DEFAULT AS be_cd ,
            GrossRIName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.GrossRI; 
    

