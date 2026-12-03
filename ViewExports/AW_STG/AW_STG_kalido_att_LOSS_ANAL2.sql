
CREATE VIEW kalido.att_LOSS_ANAL2
AS

    SELECT  LOSS_ANLYS2_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_ANLYS2_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimLossAnalysis2 

	UNION

    SELECT  LOSS_ANLYS2_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_ANLYS2_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.LossAnalysis2 ; 
	    

