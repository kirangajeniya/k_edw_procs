CREATE VIEW mdm.[Events_Not_In_Data]
/*WITH ENCRYPTION*/
AS SELECT 
     T.ID AS ID
    ,T.MUID AS MUID 
    ,V.Name AS VersionName
    ,V.Display_ID AS VersionNumber
    ,V.ID AS Version_ID
    ,DV.Name AS VersionFlag
    ,T.[Name] AS [Name]
    ,T.[Code] AS [Code]
    ,T.[ChangeTrackingMask] AS [ChangeTrackingMask]
    ,[Jurisdiction].Code AS [Jurisdiction_Code]
    ,[Jurisdiction].Name AS [Jurisdiction_Name]
    ,T.[uda_78_1434] AS [Jurisdiction_ID]
    ,[Solvency Class].Code AS [Solvency Class_Code]
    ,[Solvency Class].Name AS [Solvency Class_Name]
    ,T.[uda_78_1435] AS [Solvency Class_ID]
    ,T.[uda_78_1436] AS [Events Not In Data Factor Premium Provision]
    ,[Apply to Claim Provision].Code AS [Apply to Claim Provision_Code]
    ,[Apply to Claim Provision].Name AS [Apply to Claim Provision_Name]
    ,T.[uda_78_1682] AS [Apply to Claim Provision_ID]
    ,T.[uda_78_2005] AS [Events Not In Data Factor Claim Provision]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_78_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction] ON [Jurisdiction].ID = T.[uda_78_1434]
    AND [Jurisdiction].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class] ON [Solvency Class].ID = T.[uda_78_1435]
    AND [Solvency Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Apply to Claim Provision] ON [Apply to Claim Provision].ID = T.[uda_78_1682]
    AND [Apply to Claim Provision].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
