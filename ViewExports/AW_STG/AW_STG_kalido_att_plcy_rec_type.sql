
CREATE VIEW kalido.att_plcy_rec_type
AS

    SELECT  PolicyRecordTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyRecordTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PolicyRecordType; 


