
CREATE VIEW mdm.[viw_SYSTEM_2_46_CHILDATTRIBUTES]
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
    ,[Region].Code AS [Region]
    , T.[uda_46_991] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
FROM mdm.[tbl_2_46_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_35_EN] AS [Region]
    ON [Region].ID = T.[uda_46_991] AND [Region].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
