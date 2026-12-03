CREATE VIEW mdm.[Country]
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
    ,T.[uda_60_1068] AS [ISO Alpha-2 Code]
    ,T.[uda_60_1069] AS [ISO Alpha-3 Code]
    ,[ISO Standard].Code AS [ISO Standard_Code]
    ,[ISO Standard].Name AS [ISO Standard_Name]
    ,T.[uda_60_1067] AS [ISO Standard_ID]
    ,T.[uda_60_1070] AS [ISO Numeric]
    ,T.[uda_60_1071] AS [ISO English Short Name]
    ,T.[uda_60_1072] AS [ISO French Short Name]
    ,[Lloyds Materiality].Code AS [Lloyds Materiality_Code]
    ,[Lloyds Materiality].Name AS [Lloyds Materiality_Name]
    ,T.[uda_60_1073] AS [Lloyds Materiality_ID]
    ,T.[uda_60_1074] AS [Lloyds Country Code]
    ,[European Economic Area Member].Code AS [European Economic Area Member_Code]
    ,[European Economic Area Member].Name AS [European Economic Area Member_Name]
    ,T.[uda_60_1075] AS [European Economic Area Member_ID]
    ,[AW Targeted].Code AS [AW Targeted_Code]
    ,[AW Targeted].Name AS [AW Targeted_Name]
    ,T.[uda_60_1076] AS [AW Targeted_ID]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality_Code]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality_Name]
    ,T.[uda_60_1306] AS [EIOPA Materiality_ID]
    ,[Solvency Region].Code AS [Solvency Region_Code]
    ,[Solvency Region].Name AS [Solvency Region_Name]
    ,T.[uda_60_1307] AS [Solvency Region_ID]
    ,[AW White List].Code AS [AW White List_Code]
    ,[AW White List].Name AS [AW White List_Name]
    ,T.[uda_60_1473] AS [AW White List_ID]
    ,T.[uda_60_1871] AS [Lloyds Solvency Country]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_60_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_59_EN] AS [ISO Standard] ON [ISO Standard].ID = T.[uda_60_1067]
    AND [ISO Standard].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Lloyds Materiality] ON [Lloyds Materiality].ID = T.[uda_60_1073]
    AND [Lloyds Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [European Economic Area Member] ON [European Economic Area Member].ID = T.[uda_60_1075]
    AND [European Economic Area Member].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [AW Targeted] ON [AW Targeted].ID = T.[uda_60_1076]
    AND [AW Targeted].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality] ON [EIOPA Materiality].ID = T.[uda_60_1306]
    AND [EIOPA Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_70_EN] AS [Solvency Region] ON [Solvency Region].ID = T.[uda_60_1307]
    AND [Solvency Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_80_EN] AS [AW White List] ON [AW White List].ID = T.[uda_60_1473]
    AND [AW White List].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
