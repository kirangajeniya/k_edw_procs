
CREATE VIEW kalido.att_LOSS_ANAL3
AS

    SELECT  LOSS_ANLYS3_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_ANLYS3_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    edw_staging.genius.ClaimLossAnalysis3; 
    

