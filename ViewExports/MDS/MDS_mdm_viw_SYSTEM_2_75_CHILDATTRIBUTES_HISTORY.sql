
CREATE VIEW mdm.[viw_SYSTEM_2_75_CHILDATTRIBUTES_HISTORY]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID AS HS_ID
    ,T.Status_ID
    ,T.EN_ID AS ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ID AS LastChgTS
    --Auditing columns (Creation)
    ,T.EnterDTM
    ,T.EnterUserID
    ,eu.[UserName] AS EnterUserName
    ,eu.MUID AS EnterUserMuid

    --Auditing columns (Updates)
    ,T.LastChgDTM
    ,T.LastChgUserID
    ,lcu.[UserName] AS LastChgUserName
    ,lcu.MUID AS LastChgUserMuid

    --Custom attributes
    ,[Sun Ledger].Code AS [Sun Ledger]
    , T.[uda_75_1397] AS [Sun Ledger.ID]
    ,[Sun Ledger].MUID AS [Sun Ledger.MUID]
    ,[Sun Ledger].Name AS [Sun Ledger.Name]
FROM mdm.[tbl_2_75_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_71_EN] AS [Sun Ledger]
    ON [Sun Ledger].ID = T.[uda_75_1397] AND [Sun Ledger].Version_ID = T.Version_ID
