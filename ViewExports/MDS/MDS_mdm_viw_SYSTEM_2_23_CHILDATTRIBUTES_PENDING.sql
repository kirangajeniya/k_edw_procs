
CREATE VIEW mdm.[viw_SYSTEM_2_23_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_23_520], NCHAR(0) /* @SysNull_Text */) AS [Technical]
            ,CASE WHEN T.[uda_23_520] IS NULL THEN 0 ELSE 1 END AS [Technical.IsChanged]
    ,[QMA Category].Code AS [QMA Category]
    , T.[uda_23_521] AS [QMA Category.ID]
    ,[QMA Category].MUID AS [QMA Category.MUID]
    ,[QMA Category].Name AS [QMA Category.Name]
    ,CASE WHEN T.[uda_23_521]IS NULL THEN 0 ELSE 1 END AS [QMA Category.IsChanged]
            ,NULLIF(T.[uda_23_1363], NCHAR(0) /* @SysNull_Text */) AS [Type]
            ,CASE WHEN T.[uda_23_1363] IS NULL THEN 0 ELSE 1 END AS [Type.IsChanged]
    ,[Measure Type].Code AS [Measure Type]
    , T.[uda_23_1364] AS [Measure Type.ID]
    ,[Measure Type].MUID AS [Measure Type.MUID]
    ,[Measure Type].Name AS [Measure Type.Name]
    ,CASE WHEN T.[uda_23_1364]IS NULL THEN 0 ELSE 1 END AS [Measure Type.IsChanged]
            ,NULLIF(T.[uda_23_1870], -98765432101234567890/* @SysNull_Number */) AS [Subledger Multiplier]
            ,CASE WHEN T.[uda_23_1870] IS NULL THEN 0 ELSE 1 END AS [Subledger Multiplier.IsChanged]
FROM mdm.[tbl_2_23_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_23_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_20_EN] AS [QMA Category]
    ON [QMA Category].ID = T.[uda_23_521] AND [QMA Category].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_74_EN] AS [Measure Type]
    ON [Measure Type].ID = T.[uda_23_1364] AND [Measure Type].Version_ID = T.Version_ID
