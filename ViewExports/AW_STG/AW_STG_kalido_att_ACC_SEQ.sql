
CREATE VIEW kalido.att_ACC_SEQ
AS

    SELECT  AccumulationSeqCode COLLATE DATABASE_DEFAULT AS be_cd ,
            AccumulationSeqName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.AccumulationSeq; 
    

