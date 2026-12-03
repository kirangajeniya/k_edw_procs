
CREATE VIEW mdm.[viw_SYSTEM_2_22_CHILDATTRIBUTES_PENDING]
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
    ,[Localised Risk].Code AS [Localised Risk]
    , T.[uda_22_1094] AS [Localised Risk.ID]
    ,[Localised Risk].MUID AS [Localised Risk.MUID]
    ,[Localised Risk].Name AS [Localised Risk.Name]
    ,CASE WHEN T.[uda_22_1094]IS NULL THEN 0 ELSE 1 END AS [Localised Risk.IsChanged]
            ,NULLIF(T.[uda_22_1309], NCHAR(0) /* @SysNull_Text */) AS [Eiopa Line of Business]
            ,CASE WHEN T.[uda_22_1309] IS NULL THEN 0 ELSE 1 END AS [Eiopa Line of Business.IsChanged]
    ,[Solvency Line of Business].Code AS [Solvency Line of Business]
    , T.[uda_22_1721] AS [Solvency Line of Business.ID]
    ,[Solvency Line of Business].MUID AS [Solvency Line of Business.MUID]
    ,[Solvency Line of Business].Name AS [Solvency Line of Business.Name]
    ,CASE WHEN T.[uda_22_1721]IS NULL THEN 0 ELSE 1 END AS [Solvency Line of Business.IsChanged]
            ,NULLIF(T.[uda_22_2028], -98765432101234567890/* @SysNull_Number */) AS [EIOPA SII Line of Business Number]
            ,CASE WHEN T.[uda_22_2028] IS NULL THEN 0 ELSE 1 END AS [EIOPA SII Line of Business Number.IsChanged]
            ,NULLIF(T.[uda_22_2029], -98765432101234567890/* @SysNull_Number */) AS [EUC L10 Coding]
            ,CASE WHEN T.[uda_22_2029] IS NULL THEN 0 ELSE 1 END AS [EUC L10 Coding.IsChanged]
FROM mdm.[tbl_2_22_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_22_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Localised Risk]
    ON [Localised Risk].ID = T.[uda_22_1094] AND [Localised Risk].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_92_EN] AS [Solvency Line of Business]
    ON [Solvency Line of Business].ID = T.[uda_22_1721] AND [Solvency Line of Business].Version_ID = T.Version_ID
