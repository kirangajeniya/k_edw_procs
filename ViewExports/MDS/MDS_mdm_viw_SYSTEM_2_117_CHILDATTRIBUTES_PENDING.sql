
CREATE VIEW mdm.[viw_SYSTEM_2_117_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_117_2271], NCHAR(0) /* @SysNull_Text */) AS [Pseudonuym]
            ,CASE WHEN T.[uda_117_2271] IS NULL THEN 0 ELSE 1 END AS [Pseudonuym.IsChanged]
    ,[Status].Code AS [Status]
    , T.[uda_117_2272] AS [Status.ID]
    ,[Status].MUID AS [Status.MUID]
    ,[Status].Name AS [Status.Name]
    ,CASE WHEN T.[uda_117_2272]IS NULL THEN 0 ELSE 1 END AS [Status.IsChanged]
            ,NULLIF(T.[uda_117_2273], NCHAR(0) /* @SysNull_Text */) AS [Managing Agent Name]
            ,CASE WHEN T.[uda_117_2273] IS NULL THEN 0 ELSE 1 END AS [Managing Agent Name.IsChanged]
            ,NULLIF(T.[uda_117_2274], NCHAR(0) /* @SysNull_Text */) AS [Lloyd's Europe CSN]
            ,CASE WHEN T.[uda_117_2274] IS NULL THEN 0 ELSE 1 END AS [Lloyd's Europe CSN.IsChanged]
            ,NULLIF(T.[uda_117_2275], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_117_2275] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_2_117_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_117_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_118_EN] AS [Status]
    ON [Status].ID = T.[uda_117_2272] AND [Status].Version_ID = T.Version_ID
