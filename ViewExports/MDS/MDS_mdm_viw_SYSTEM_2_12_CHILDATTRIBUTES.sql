
CREATE VIEW mdm.[viw_SYSTEM_2_12_CHILDATTRIBUTES]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ValidationStatus_ID
    ,T.ChangeTrackingMask
    ,T.LastChgTS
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
    ,[Material Currency].Code AS [Material Currency]
    , T.[uda_12_504] AS [Material Currency.ID]
    ,[Material Currency].MUID AS [Material Currency.MUID]
    ,[Material Currency].Name AS [Material Currency.Name]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality]
    , T.[uda_12_1437] AS [EIOPA Materiality.ID]
    ,[EIOPA Materiality].MUID AS [EIOPA Materiality.MUID]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality.Name]
FROM mdm.[tbl_2_12_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Material Currency]
    ON [Material Currency].ID = T.[uda_12_504] AND [Material Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality]
    ON [EIOPA Materiality].ID = T.[uda_12_1437] AND [EIOPA Materiality].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
