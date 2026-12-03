
CREATE VIEW kalido.att_plcy_intrnl_stat
AS

    SELECT  PolicyInternalStatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyInternalStatusName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PolicyInternalStatus; 
    

