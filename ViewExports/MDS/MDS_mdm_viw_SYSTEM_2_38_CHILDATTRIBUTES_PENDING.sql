
CREATE VIEW mdm.[viw_SYSTEM_2_38_CHILDATTRIBUTES_PENDING]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.CS_ID
    ,T.ID AS PD_ID
    ,T.Status_ID
    ,T.EN_ID AS ID
    ,T.MUID
    ,T.Version_ID
    ,NULLIF(T.Code, NCHAR(0) /* @SysNull_Text */) AS [Code]
    ,CASE WHEN T.Code IS NULL THEN 0 ELSE 1 END AS [Code.IsChanged]
    ,NULLIF(T.Name, NCHAR(0) /* @SysNull_Text */) AS [Name]
    ,CASE WHEN T.Name IS NULL THEN 0 ELSE 1 END AS [Name.IsChanged]
    ,T.Revision_ID AS LastChgTS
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
            ,NULLIF(T.[uda_38_2006], NCHAR(0) /* @SysNull_Text */) AS [QMA104 Segmental Category]
            ,CASE WHEN T.[uda_38_2006] IS NULL THEN 0 ELSE 1 END AS [QMA104 Segmental Category.IsChanged]
            ,NULLIF(T.[uda_38_2007], NCHAR(0) /* @SysNull_Text */) AS [Lloyds Market Commentary Classes]
            ,CASE WHEN T.[uda_38_2007] IS NULL THEN 0 ELSE 1 END AS [Lloyds Market Commentary Classes.IsChanged]
            ,NULLIF(T.[uda_38_2008], NCHAR(0) /* @SysNull_Text */) AS [QMA104R Market Commentary classes]
            ,CASE WHEN T.[uda_38_2008] IS NULL THEN 0 ELSE 1 END AS [QMA104R Market Commentary classes.IsChanged]
            ,NULLIF(T.[uda_38_2978], -98765432101234567890/* @SysNull_Number */) AS [First Year of Account]
            ,CASE WHEN T.[uda_38_2978] IS NULL THEN 0 ELSE 1 END AS [First Year of Account.IsChanged]
            ,NULLIF(T.[uda_38_2979], -98765432101234567890/* @SysNull_Number */) AS [Last Year of Account]
            ,CASE WHEN T.[uda_38_2979] IS NULL THEN 0 ELSE 1 END AS [Last Year of Account.IsChanged]
FROM mdm.[tbl_2_38_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_38_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
