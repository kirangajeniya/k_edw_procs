
CREATE VIEW mdm.[viw_SYSTEM_2_117_CHILDATTRIBUTES]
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
    ,T.[uda_117_2271] AS [Pseudonuym]
    ,[Status].Code AS [Status]
    , T.[uda_117_2272] AS [Status.ID]
    ,[Status].MUID AS [Status.MUID]
    ,[Status].Name AS [Status.Name]
    ,T.[uda_117_2273] AS [Managing Agent Name]
    ,T.[uda_117_2274] AS [Lloyd's Europe CSN]
    ,T.[uda_117_2275] AS [Comments]
FROM mdm.[tbl_2_117_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_118_EN] AS [Status]
    ON [Status].ID = T.[uda_117_2272] AND [Status].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
