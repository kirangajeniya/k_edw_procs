CREATE VIEW mdm.[Lloyds_Risk_Code_Segmental_Class_Mapping]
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
    ,T.[uda_41_723] AS [Lloyds Risk Code_ID]
    ,[Lloyds Segmental Class Flag].Code AS [Lloyds Segmental Class Flag_Code]
    ,[Lloyds Segmental Class Flag].Name AS [Lloyds Segmental Class Flag_Name]
    ,T.[uda_41_724] AS [Lloyds Segmental Class Flag_ID]
    ,[Lloyds Segmental Class].Code AS [Lloyds Segmental Class_Code]
    ,[Lloyds Segmental Class].Name AS [Lloyds Segmental Class_Name]
    ,T.[uda_41_725] AS [Lloyds Segmental Class_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_41_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code] ON [Lloyds Risk Code].ID = T.[uda_41_723]
    AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_39_EN] AS [Lloyds Segmental Class Flag] ON [Lloyds Segmental Class Flag].ID = T.[uda_41_724]
    AND [Lloyds Segmental Class Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_40_EN] AS [Lloyds Segmental Class] ON [Lloyds Segmental Class].ID = T.[uda_41_725]
    AND [Lloyds Segmental Class].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
