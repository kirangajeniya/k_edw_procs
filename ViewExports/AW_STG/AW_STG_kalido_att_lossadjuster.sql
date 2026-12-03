
CREATE VIEW kalido.att_lossadjuster
AS

    SELECT  LossAdjusterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            LossAdjusterName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.LossAdjuster; 
    

