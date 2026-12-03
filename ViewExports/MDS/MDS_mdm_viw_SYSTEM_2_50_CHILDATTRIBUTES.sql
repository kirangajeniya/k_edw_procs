
CREATE VIEW mdm.[viw_SYSTEM_2_50_CHILDATTRIBUTES]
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
    ,[Branch].Code AS [Branch]
    , T.[uda_50_996] AS [Branch.ID]
    ,[Branch].MUID AS [Branch.MUID]
    ,[Branch].Name AS [Branch.Name]
    ,[YOA].Code AS [YOA]
    , T.[uda_50_997] AS [YOA.ID]
    ,[YOA].MUID AS [YOA.MUID]
    ,[YOA].Name AS [YOA.Name]
    ,[UMR].Code AS [UMR]
    , T.[uda_50_998] AS [UMR.ID]
    ,[UMR].MUID AS [UMR.MUID]
    ,[UMR].Name AS [UMR.Name]
FROM mdm.[tbl_2_50_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_45_EN] AS [Branch]
    ON [Branch].ID = T.[uda_50_996] AND [Branch].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA]
    ON [YOA].ID = T.[uda_50_997] AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_55_EN] AS [UMR]
    ON [UMR].ID = T.[uda_50_998] AND [UMR].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
