	CREATE VIEW [dbo].[V_EDW_POLICY_ISSUANCE] AS 
            SELECT  'D' + CASE WHEN LEN(subid) < 6
                               THEN REPLICATE('0', 6 - LEN(subid)) + subid
                               ELSE subid
                          END AS PolicyCode ,
                    *
            --INTO    SRC_DRW_DB.dbo.V_EDW_POLICY_ISSUANCE
            FROM    AW_SRC.[darwin].[V_EDW_POLICY_ISSUANCE]

