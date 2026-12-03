CREATE VIEW mdm.[Lloyds_Branch_UMR_YOA_Mapping]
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
    ,[Branch].Code AS [Branch_Code]
    ,[Branch].Name AS [Branch_Name]
    ,T.[uda_50_996] AS [Branch_ID]
    ,[YOA].Code AS [YOA_Code]
    ,[YOA].Name AS [YOA_Name]
    ,T.[uda_50_997] AS [YOA_ID]
    ,[UMR].Code AS [UMR_Code]
    ,[UMR].Name AS [UMR_Name]
    ,T.[uda_50_998] AS [UMR_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_50_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_45_EN] AS [Branch] ON [Branch].ID = T.[uda_50_996]
    AND [Branch].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA] ON [YOA].ID = T.[uda_50_997]
    AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_55_EN] AS [UMR] ON [UMR].ID = T.[uda_50_998]
    AND [UMR].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
