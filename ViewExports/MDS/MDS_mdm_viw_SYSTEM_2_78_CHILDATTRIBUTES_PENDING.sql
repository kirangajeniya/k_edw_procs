
CREATE VIEW mdm.[viw_SYSTEM_2_78_CHILDATTRIBUTES_PENDING]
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
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_78_1434] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,CASE WHEN T.[uda_78_1434]IS NULL THEN 0 ELSE 1 END AS [Jurisdiction.IsChanged]
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_78_1435] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
    ,CASE WHEN T.[uda_78_1435]IS NULL THEN 0 ELSE 1 END AS [Solvency Class.IsChanged]
            ,NULLIF(T.[uda_78_1436], -98765432101234567890/* @SysNull_Number */) AS [Events Not In Data Factor Premium Provision]
            ,CASE WHEN T.[uda_78_1436] IS NULL THEN 0 ELSE 1 END AS [Events Not In Data Factor Premium Provision.IsChanged]
    ,[Apply to Claim Provision].Code AS [Apply to Claim Provision]
    , T.[uda_78_1682] AS [Apply to Claim Provision.ID]
    ,[Apply to Claim Provision].MUID AS [Apply to Claim Provision.MUID]
    ,[Apply to Claim Provision].Name AS [Apply to Claim Provision.Name]
    ,CASE WHEN T.[uda_78_1682]IS NULL THEN 0 ELSE 1 END AS [Apply to Claim Provision.IsChanged]
            ,NULLIF(T.[uda_78_2005], -98765432101234567890/* @SysNull_Number */) AS [Events Not In Data Factor Claim Provision]
            ,CASE WHEN T.[uda_78_2005] IS NULL THEN 0 ELSE 1 END AS [Events Not In Data Factor Claim Provision.IsChanged]
FROM mdm.[tbl_2_78_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_78_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_78_1434] AND [Jurisdiction].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_78_1435] AND [Solvency Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Apply to Claim Provision]
    ON [Apply to Claim Provision].ID = T.[uda_78_1682] AND [Apply to Claim Provision].Version_ID = T.Version_ID
