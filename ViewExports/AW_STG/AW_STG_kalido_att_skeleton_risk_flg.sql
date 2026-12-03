
CREATE VIEW kalido.att_skeleton_risk_flg
AS

    SELECT  SKELETON_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SKELETON_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.Skeleton; 


