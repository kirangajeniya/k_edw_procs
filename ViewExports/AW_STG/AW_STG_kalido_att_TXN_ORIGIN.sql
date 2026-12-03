
CREATE VIEW kalido.att_TXN_ORIGIN
AS

    SELECT  TRANS_ORGN_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            TRANS_ORGN_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.TransactionOrigin; 
    

