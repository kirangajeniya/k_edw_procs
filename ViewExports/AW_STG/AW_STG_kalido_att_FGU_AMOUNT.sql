
CREATE VIEW kalido.att_FGU_AMOUNT
AS

    SELECT  FGU_AMT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            FGU_AMT_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.FGUAmount; 
    

