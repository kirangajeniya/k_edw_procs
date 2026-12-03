
CREATE VIEW mdm.[viw_SYSTEM_2_78_CHILDATTRIBUTES]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ValidationStatus_ID
    ,T.ChangeTrackingMask
    ,T.LastChgTS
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
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_78_1435] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
    ,T.[uda_78_1436] AS [Events Not In Data Factor Premium Provision]
    ,[Apply to Claim Provision].Code AS [Apply to Claim Provision]
    , T.[uda_78_1682] AS [Apply to Claim Provision.ID]
    ,[Apply to Claim Provision].MUID AS [Apply to Claim Provision.MUID]
    ,[Apply to Claim Provision].Name AS [Apply to Claim Provision.Name]
    ,T.[uda_78_2005] AS [Events Not In Data Factor Claim Provision]
FROM mdm.[tbl_2_78_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_78_1434] AND [Jurisdiction].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_78_1435] AND [Solvency Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Apply to Claim Provision]
    ON [Apply to Claim Provision].ID = T.[uda_78_1682] AND [Apply to Claim Provision].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
