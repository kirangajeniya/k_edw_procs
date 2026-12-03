CREATE VIEW mdm.[Lloyds_Permitted_Risk_Codes]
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
    ,[Year Of Account].Code AS [Year Of Account_Code]
    ,[Year Of Account].Name AS [Year Of Account_Name]
    ,T.[uda_66_1206] AS [Year Of Account_ID]
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code_Code]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code_Name]
    ,T.[uda_66_1207] AS [Lloyds Risk Code_ID]
    ,[Permitted Flag].Code AS [Permitted Flag_Code]
    ,[Permitted Flag].Name AS [Permitted Flag_Name]
    ,T.[uda_66_1208] AS [Permitted Flag_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_66_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account] ON [Year Of Account].ID = T.[uda_66_1206]
    AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code] ON [Lloyds Risk Code].ID = T.[uda_66_1207]
    AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Permitted Flag] ON [Permitted Flag].ID = T.[uda_66_1208]
    AND [Permitted Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
