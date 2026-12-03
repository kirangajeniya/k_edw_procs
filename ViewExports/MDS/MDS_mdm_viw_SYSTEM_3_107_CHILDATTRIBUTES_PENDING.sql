
CREATE VIEW mdm.[viw_SYSTEM_3_107_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_107_1999], NCHAR(0) /* @SysNull_Text */) AS [Area]
            ,CASE WHEN T.[uda_107_1999] IS NULL THEN 0 ELSE 1 END AS [Area.IsChanged]
            ,NULLIF(T.[uda_107_2000], NCHAR(0) /* @SysNull_Text */) AS [Object Type]
            ,CASE WHEN T.[uda_107_2000] IS NULL THEN 0 ELSE 1 END AS [Object Type.IsChanged]
            ,NULLIF(T.[uda_107_2001], NCHAR(0) /* @SysNull_Text */) AS [Object Path]
            ,CASE WHEN T.[uda_107_2001] IS NULL THEN 0 ELSE 1 END AS [Object Path.IsChanged]
            ,NULLIF(T.[uda_107_2002], NCHAR(0) /* @SysNull_Text */) AS [QueryItem]
            ,CASE WHEN T.[uda_107_2002] IS NULL THEN 0 ELSE 1 END AS [QueryItem.IsChanged]
            ,NULLIF(T.[uda_107_2003], NCHAR(0) /* @SysNull_Text */) AS [Package]
            ,CASE WHEN T.[uda_107_2003] IS NULL THEN 0 ELSE 1 END AS [Package.IsChanged]
            ,NULLIF(T.[uda_107_2004], NCHAR(0) /* @SysNull_Text */) AS [FileDate]
            ,CASE WHEN T.[uda_107_2004] IS NULL THEN 0 ELSE 1 END AS [FileDate.IsChanged]
FROM mdm.[tbl_3_107_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_107_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
