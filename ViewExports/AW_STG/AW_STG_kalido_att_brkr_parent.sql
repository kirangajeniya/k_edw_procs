
CREATE VIEW [kalido].[att_brkr_parent]
AS

    SELECT  PARENT_COMPANY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            PARENT_COMPANY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.tirs.brokerParent


