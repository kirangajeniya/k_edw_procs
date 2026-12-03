
CREATE VIEW mdm.[viw_SYSTEM_2_38_CHILDATTRIBUTES_HISTORY]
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
    ,T.[uda_38_2006] AS [QMA104 Segmental Category]
    ,T.[uda_38_2007] AS [Lloyds Market Commentary Classes]
    ,T.[uda_38_2008] AS [QMA104R Market Commentary classes]
    ,T.[uda_38_2978] AS [First Year of Account]
    ,T.[uda_38_2979] AS [Last Year of Account]
FROM mdm.[tbl_2_38_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
