CREATE VIEW mdm.[Solvency_Class]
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
    ,[Localised Risk].Code AS [Localised Risk_Code]
    ,[Localised Risk].Name AS [Localised Risk_Name]
    ,T.[uda_22_1094] AS [Localised Risk_ID]
    ,T.[uda_22_1309] AS [Eiopa Line of Business]
    ,[Solvency Line of Business].Code AS [Solvency Line of Business_Code]
    ,[Solvency Line of Business].Name AS [Solvency Line of Business_Name]
    ,T.[uda_22_1721] AS [Solvency Line of Business_ID]
    ,T.[uda_22_2028] AS [EIOPA SII Line of Business Number]
    ,T.[uda_22_2029] AS [EUC L10 Coding]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_22_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_59_EN] AS [Localised Risk] ON [Localised Risk].ID = T.[uda_22_1094]
    AND [Localised Risk].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_92_EN] AS [Solvency Line of Business] ON [Solvency Line of Business].ID = T.[uda_22_1721]
    AND [Solvency Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
