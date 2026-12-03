CREATE VIEW mdm.[Lloyds_Solvency_Class_Mapping]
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
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code_Code]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code_Name]
    ,T.[uda_73_1343] AS [Lloyds Risk Code_ID]
    ,[Lloyds Method of Placement].Code AS [Lloyds Method of Placement_Code]
    ,[Lloyds Method of Placement].Name AS [Lloyds Method of Placement_Name]
    ,T.[uda_73_1344] AS [Lloyds Method of Placement_ID]
    ,[Solvency Class].Code AS [Solvency Class_Code]
    ,[Solvency Class].Name AS [Solvency Class_Name]
    ,T.[uda_73_1345] AS [Solvency Class_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_73_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code] ON [Lloyds Risk Code].ID = T.[uda_73_1343]
    AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_72_EN] AS [Lloyds Method of Placement] ON [Lloyds Method of Placement].ID = T.[uda_73_1344]
    AND [Lloyds Method of Placement].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class] ON [Solvency Class].ID = T.[uda_73_1345]
    AND [Solvency Class].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
