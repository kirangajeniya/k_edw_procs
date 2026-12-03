
CREATE VIEW mdm.[viw_SYSTEM_2_7_CHILDATTRIBUTES_PENDING]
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
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_7_494] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
    ,CASE WHEN T.[uda_7_494]IS NULL THEN 0 ELSE 1 END AS [Solvency Class.IsChanged]
            ,NULLIF(T.[uda_7_495], -98765432101234567890/* @SysNull_Number */) AS [Binary Factor Premium Provision]
            ,CASE WHEN T.[uda_7_495] IS NULL THEN 0 ELSE 1 END AS [Binary Factor Premium Provision.IsChanged]
            ,NULLIF(T.[uda_7_1813], -98765432101234567890/* @SysNull_Number */) AS [Binary Factor Claim Provision]
            ,CASE WHEN T.[uda_7_1813] IS NULL THEN 0 ELSE 1 END AS [Binary Factor Claim Provision.IsChanged]
FROM mdm.[tbl_2_7_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_7_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_7_494] AND [Solvency Class].Version_ID = T.Version_ID
