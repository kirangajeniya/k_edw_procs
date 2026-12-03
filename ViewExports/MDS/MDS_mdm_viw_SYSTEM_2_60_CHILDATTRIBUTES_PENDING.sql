
CREATE VIEW mdm.[viw_SYSTEM_2_60_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_60_1068], NCHAR(0) /* @SysNull_Text */) AS [ISO Alpha-2 Code]
            ,CASE WHEN T.[uda_60_1068] IS NULL THEN 0 ELSE 1 END AS [ISO Alpha-2 Code.IsChanged]
            ,NULLIF(T.[uda_60_1069], NCHAR(0) /* @SysNull_Text */) AS [ISO Alpha-3 Code]
            ,CASE WHEN T.[uda_60_1069] IS NULL THEN 0 ELSE 1 END AS [ISO Alpha-3 Code.IsChanged]
    ,[ISO Standard].Code AS [ISO Standard]
    , T.[uda_60_1067] AS [ISO Standard.ID]
    ,[ISO Standard].MUID AS [ISO Standard.MUID]
    ,[ISO Standard].Name AS [ISO Standard.Name]
    ,CASE WHEN T.[uda_60_1067]IS NULL THEN 0 ELSE 1 END AS [ISO Standard.IsChanged]
            ,NULLIF(T.[uda_60_1070], -98765432101234567890/* @SysNull_Number */) AS [ISO Numeric]
            ,CASE WHEN T.[uda_60_1070] IS NULL THEN 0 ELSE 1 END AS [ISO Numeric.IsChanged]
            ,NULLIF(T.[uda_60_1071], NCHAR(0) /* @SysNull_Text */) AS [ISO English Short Name]
            ,CASE WHEN T.[uda_60_1071] IS NULL THEN 0 ELSE 1 END AS [ISO English Short Name.IsChanged]
            ,NULLIF(T.[uda_60_1072], NCHAR(0) /* @SysNull_Text */) AS [ISO French Short Name]
            ,CASE WHEN T.[uda_60_1072] IS NULL THEN 0 ELSE 1 END AS [ISO French Short Name.IsChanged]
    ,[Lloyds Materiality].Code AS [Lloyds Materiality]
    , T.[uda_60_1073] AS [Lloyds Materiality.ID]
    ,[Lloyds Materiality].MUID AS [Lloyds Materiality.MUID]
    ,[Lloyds Materiality].Name AS [Lloyds Materiality.Name]
    ,CASE WHEN T.[uda_60_1073]IS NULL THEN 0 ELSE 1 END AS [Lloyds Materiality.IsChanged]
            ,NULLIF(T.[uda_60_1074], NCHAR(0) /* @SysNull_Text */) AS [Lloyds Country Code]
            ,CASE WHEN T.[uda_60_1074] IS NULL THEN 0 ELSE 1 END AS [Lloyds Country Code.IsChanged]
    ,[European Economic Area Member].Code AS [European Economic Area Member]
    , T.[uda_60_1075] AS [European Economic Area Member.ID]
    ,[European Economic Area Member].MUID AS [European Economic Area Member.MUID]
    ,[European Economic Area Member].Name AS [European Economic Area Member.Name]
    ,CASE WHEN T.[uda_60_1075]IS NULL THEN 0 ELSE 1 END AS [European Economic Area Member.IsChanged]
    ,[AW Targeted].Code AS [AW Targeted]
    , T.[uda_60_1076] AS [AW Targeted.ID]
    ,[AW Targeted].MUID AS [AW Targeted.MUID]
    ,[AW Targeted].Name AS [AW Targeted.Name]
    ,CASE WHEN T.[uda_60_1076]IS NULL THEN 0 ELSE 1 END AS [AW Targeted.IsChanged]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality]
    , T.[uda_60_1306] AS [EIOPA Materiality.ID]
    ,[EIOPA Materiality].MUID AS [EIOPA Materiality.MUID]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality.Name]
    ,CASE WHEN T.[uda_60_1306]IS NULL THEN 0 ELSE 1 END AS [EIOPA Materiality.IsChanged]
    ,[Solvency Region].Code AS [Solvency Region]
    , T.[uda_60_1307] AS [Solvency Region.ID]
    ,[Solvency Region].MUID AS [Solvency Region.MUID]
    ,[Solvency Region].Name AS [Solvency Region.Name]
    ,CASE WHEN T.[uda_60_1307]IS NULL THEN 0 ELSE 1 END AS [Solvency Region.IsChanged]
    ,[AW White List].Code AS [AW White List]
    , T.[uda_60_1473] AS [AW White List.ID]
    ,[AW White List].MUID AS [AW White List.MUID]
    ,[AW White List].Name AS [AW White List.Name]
    ,CASE WHEN T.[uda_60_1473]IS NULL THEN 0 ELSE 1 END AS [AW White List.IsChanged]
            ,NULLIF(T.[uda_60_1871], NCHAR(0) /* @SysNull_Text */) AS [Lloyds Solvency Country]
            ,CASE WHEN T.[uda_60_1871] IS NULL THEN 0 ELSE 1 END AS [Lloyds Solvency Country.IsChanged]
FROM mdm.[tbl_2_60_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_60_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [ISO Standard]
    ON [ISO Standard].ID = T.[uda_60_1067] AND [ISO Standard].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Lloyds Materiality]
    ON [Lloyds Materiality].ID = T.[uda_60_1073] AND [Lloyds Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [European Economic Area Member]
    ON [European Economic Area Member].ID = T.[uda_60_1075] AND [European Economic Area Member].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [AW Targeted]
    ON [AW Targeted].ID = T.[uda_60_1076] AND [AW Targeted].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality]
    ON [EIOPA Materiality].ID = T.[uda_60_1306] AND [EIOPA Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_70_EN] AS [Solvency Region]
    ON [Solvency Region].ID = T.[uda_60_1307] AND [Solvency Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_80_EN] AS [AW White List]
    ON [AW White List].ID = T.[uda_60_1473] AND [AW White List].Version_ID = T.Version_ID
