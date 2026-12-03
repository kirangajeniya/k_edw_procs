
CREATE VIEW mdm.[viw_SYSTEM_2_112_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_112_2149], -98765432101234567890/* @SysNull_Number */) AS [Amount Orig]
            ,CASE WHEN T.[uda_112_2149] IS NULL THEN 0 ELSE 1 END AS [Amount Orig.IsChanged]
            ,NULLIF(T.[uda_112_2150], -98765432101234567890/* @SysNull_Number */) AS [Amount USD]
            ,CASE WHEN T.[uda_112_2150] IS NULL THEN 0 ELSE 1 END AS [Amount USD.IsChanged]
    ,[Original Currency].Code AS [Original Currency]
    , T.[uda_112_2151] AS [Original Currency.ID]
    ,[Original Currency].MUID AS [Original Currency.MUID]
    ,[Original Currency].Name AS [Original Currency.Name]
    ,CASE WHEN T.[uda_112_2151]IS NULL THEN 0 ELSE 1 END AS [Original Currency.IsChanged]
            ,NULLIF(T.[uda_112_2152], -98765432101234567890/* @SysNull_Number */) AS [FX Rate]
            ,CASE WHEN T.[uda_112_2152] IS NULL THEN 0 ELSE 1 END AS [FX Rate.IsChanged]
FROM mdm.[tbl_2_112_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_112_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Original Currency]
    ON [Original Currency].ID = T.[uda_112_2151] AND [Original Currency].Version_ID = T.Version_ID
