CREATE VIEW mdm.[Sun_Ledger_Code]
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
    ,T.[uda_23_520] AS [Technical]
    ,[QMA Category].Code AS [QMA Category_Code]
    ,[QMA Category].Name AS [QMA Category_Name]
    ,T.[uda_23_521] AS [QMA Category_ID]
    ,T.[uda_23_1363] AS [Type]
    ,[Measure Type].Code AS [Measure Type_Code]
    ,[Measure Type].Name AS [Measure Type_Name]
    ,T.[uda_23_1364] AS [Measure Type_ID]
    ,T.[uda_23_1870] AS [Subledger Multiplier]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_23_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_20_EN] AS [QMA Category] ON [QMA Category].ID = T.[uda_23_521]
    AND [QMA Category].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_74_EN] AS [Measure Type] ON [Measure Type].ID = T.[uda_23_1364]
    AND [Measure Type].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
