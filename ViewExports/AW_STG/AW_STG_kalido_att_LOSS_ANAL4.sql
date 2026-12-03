
CREATE VIEW kalido.att_LOSS_ANAL4
AS

    SELECT  LOSS_ANLYS4_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_ANLYS4_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    edw_staging.genius.ClaimLossAnalysis4; 
    

