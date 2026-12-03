
CREATE VIEW mdm.[viw_SYSTEM_2_102_CHILDATTRIBUTES]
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
    ,[Master Policy].Code AS [Master Policy]
    , T.[uda_102_1906] AS [Master Policy.ID]
    ,[Master Policy].MUID AS [Master Policy.MUID]
    ,[Master Policy].Name AS [Master Policy.Name]
    ,[Branch].Code AS [Branch]
    , T.[uda_102_1907] AS [Branch.ID]
    ,[Branch].MUID AS [Branch.MUID]
    ,[Branch].Name AS [Branch.Name]
    ,T.[uda_102_1908] AS [Comments]
FROM mdm.[tbl_2_102_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_68_EN] AS [Master Policy]
    ON [Master Policy].ID = T.[uda_102_1906] AND [Master Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_45_EN] AS [Branch]
    ON [Branch].ID = T.[uda_102_1907] AND [Branch].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
