
CREATE VIEW mdm.[viw_SYSTEM_2_38_CHILDATTRIBUTES]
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
    ,T.[uda_38_2006] AS [QMA104 Segmental Category]
    ,T.[uda_38_2007] AS [Lloyds Market Commentary Classes]
    ,T.[uda_38_2008] AS [QMA104R Market Commentary classes]
    ,T.[uda_38_2978] AS [First Year of Account]
    ,T.[uda_38_2979] AS [Last Year of Account]
FROM mdm.[tbl_2_38_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
