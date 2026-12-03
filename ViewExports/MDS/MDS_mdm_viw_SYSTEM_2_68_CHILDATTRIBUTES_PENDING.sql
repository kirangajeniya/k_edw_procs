
CREATE VIEW mdm.[viw_SYSTEM_2_68_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_68_1252], NCHAR(0) /* @SysNull_Text */) AS [Agreement Type]
            ,CASE WHEN T.[uda_68_1252] IS NULL THEN 0 ELSE 1 END AS [Agreement Type.IsChanged]
            ,NULLIF(T.[uda_68_1253], NCHAR(0) /* @SysNull_Text */) AS [Assured Company]
            ,CASE WHEN T.[uda_68_1253] IS NULL THEN 0 ELSE 1 END AS [Assured Company.IsChanged]
    ,[Coverholder].Code AS [Coverholder]
    , T.[uda_68_1254] AS [Coverholder.ID]
    ,[Coverholder].MUID AS [Coverholder.MUID]
    ,[Coverholder].Name AS [Coverholder.Name]
    ,CASE WHEN T.[uda_68_1254]IS NULL THEN 0 ELSE 1 END AS [Coverholder.IsChanged]
FROM mdm.[tbl_2_68_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_68_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_67_EN] AS [Coverholder]
    ON [Coverholder].ID = T.[uda_68_1254] AND [Coverholder].Version_ID = T.Version_ID
