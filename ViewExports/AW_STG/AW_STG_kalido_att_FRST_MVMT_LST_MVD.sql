
CREATE VIEW kalido.att_FRST_MVMT_LST_MVD
AS

    SELECT  MVMT1_TYP1_LST_MVD_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            MVMT1_TYP1_LST_MVD_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimFirstMovementType; 
    

