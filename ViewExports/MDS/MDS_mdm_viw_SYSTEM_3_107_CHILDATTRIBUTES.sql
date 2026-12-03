
CREATE VIEW mdm.[viw_SYSTEM_3_107_CHILDATTRIBUTES]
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
    ,T.[uda_107_1999] AS [Area]
    ,T.[uda_107_2000] AS [Object Type]
    ,T.[uda_107_2001] AS [Object Path]
    ,T.[uda_107_2002] AS [QueryItem]
    ,T.[uda_107_2003] AS [Package]
    ,T.[uda_107_2004] AS [FileDate]
FROM mdm.[tbl_3_107_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
