CREATE VIEW mdm.[XS_Cas_Loss_Cost_Premise_Previous]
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
    ,[StateFiling].Code AS [StateFiling_Code]
    ,[StateFiling].Name AS [StateFiling_Name]
    ,T.[uda_156_3204] AS [StateFiling_ID]
    ,[Class].Code AS [Class_Code]
    ,[Class].Name AS [Class_Name]
    ,T.[uda_156_3205] AS [Class_ID]
    ,[Territory].Code AS [Territory_Code]
    ,[Territory].Name AS [Territory_Name]
    ,T.[uda_156_3206] AS [Territory_ID]
    ,T.[uda_156_3207] AS [LossCost]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_5_156_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_5_159_EN] AS [StateFiling] ON [StateFiling].ID = T.[uda_156_3204]
    AND [StateFiling].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class] ON [Class].ID = T.[uda_156_3205]
    AND [Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_160_EN] AS [Territory] ON [Territory].ID = T.[uda_156_3206]
    AND [Territory].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 7
    AND T.Status_ID = 1;
