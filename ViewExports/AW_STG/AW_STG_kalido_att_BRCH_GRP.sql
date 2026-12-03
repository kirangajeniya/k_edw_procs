
CREATE VIEW kalido.att_BRCH_GRP
AS

    SELECT  DISTINCT BranchGroup COLLATE DATABASE_DEFAULT AS be_cd ,
            BranchGroup COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging..[_USBranchMappings]; 
    

