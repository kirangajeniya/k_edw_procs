CREATE VIEW mdm.[Branch]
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
    ,[Lloyds_AW_Distribution_Channel].Code AS [Lloyds_AW_Distribution_Channel_Code]
    ,[Lloyds_AW_Distribution_Channel].Name AS [Lloyds_AW_Distribution_Channel_Name]
    ,T.[uda_45_987] AS [Lloyds_AW_Distribution_Channel_ID]
    ,[Lloyds_PMD_Distribution_Channel].Code AS [Lloyds_PMD_Distribution_Channel_Code]
    ,[Lloyds_PMD_Distribution_Channel].Name AS [Lloyds_PMD_Distribution_Channel_Name]
    ,T.[uda_45_988] AS [Lloyds_PMD_Distribution_Channel_ID]
    ,[Branch Group].Code AS [Branch Group_Code]
    ,[Branch Group].Name AS [Branch Group_Name]
    ,T.[uda_45_989] AS [Branch Group_ID]
    ,[Segment].Code AS [Segment_Code]
    ,[Segment].Name AS [Segment_Name]
    ,T.[uda_45_990] AS [Segment_ID]
    ,[Sun Ledger].Code AS [Sun Ledger_Code]
    ,[Sun Ledger].Name AS [Sun Ledger_Name]
    ,T.[uda_45_1304] AS [Sun Ledger_ID]
    ,[Location].Code AS [Location_Code]
    ,[Location].Name AS [Location_Name]
    ,T.[uda_45_1305] AS [Location_ID]
    ,[Legal Entity].Code AS [Legal Entity_Code]
    ,[Legal Entity].Name AS [Legal Entity_Name]
    ,T.[uda_45_1787] AS [Legal Entity_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_45_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_13_EN] AS [Lloyds_AW_Distribution_Channel] ON [Lloyds_AW_Distribution_Channel].ID = T.[uda_45_987]
    AND [Lloyds_AW_Distribution_Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_13_EN] AS [Lloyds_PMD_Distribution_Channel] ON [Lloyds_PMD_Distribution_Channel].ID = T.[uda_45_988]
    AND [Lloyds_PMD_Distribution_Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_46_EN] AS [Branch Group] ON [Branch Group].ID = T.[uda_45_989]
    AND [Branch Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_57_EN] AS [Segment] ON [Segment].ID = T.[uda_45_990]
    AND [Segment].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_71_EN] AS [Sun Ledger] ON [Sun Ledger].ID = T.[uda_45_1304]
    AND [Sun Ledger].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_61_EN] AS [Location] ON [Location].ID = T.[uda_45_1305]
    AND [Location].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_94_EN] AS [Legal Entity] ON [Legal Entity].ID = T.[uda_45_1787]
    AND [Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
