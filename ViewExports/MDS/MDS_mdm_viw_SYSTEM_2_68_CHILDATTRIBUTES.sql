
CREATE VIEW mdm.[viw_SYSTEM_2_68_CHILDATTRIBUTES]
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
    ,T.[uda_68_1252] AS [Agreement Type]
    ,T.[uda_68_1253] AS [Assured Company]
    ,[Coverholder].Code AS [Coverholder]
    , T.[uda_68_1254] AS [Coverholder.ID]
    ,[Coverholder].MUID AS [Coverholder.MUID]
    ,[Coverholder].Name AS [Coverholder.Name]
FROM mdm.[tbl_2_68_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_67_EN] AS [Coverholder]
    ON [Coverholder].ID = T.[uda_68_1254] AND [Coverholder].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
