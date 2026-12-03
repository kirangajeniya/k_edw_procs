
CREATE VIEW kalido.att_SCND_MVMT_LST_MVD
AS

    SELECT  MVMT2_TYP1_LST_MVD_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            MVMT2_TYP1_LST_MVD_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    edw_staging.genius.ClaimSecondMovementType; 
    

