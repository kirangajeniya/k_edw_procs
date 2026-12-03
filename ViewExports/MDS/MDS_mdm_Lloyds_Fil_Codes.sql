CREATE VIEW mdm.[Lloyds_Fil_Codes]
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
    ,[Country].Code AS [Country_Code]
    ,[Country].Name AS [Country_Name]
    ,T.[uda_115_2231] AS [Country_ID]
    ,[Part 7 Transferring Status].Code AS [Part 7 Transferring Status_Code]
    ,[Part 7 Transferring Status].Name AS [Part 7 Transferring Status_Name]
    ,T.[uda_115_2232] AS [Part 7 Transferring Status_ID]
    ,[Regulated Excluded Code].Code AS [Regulated Excluded Code_Code]
    ,[Regulated Excluded Code].Name AS [Regulated Excluded Code_Name]
    ,T.[uda_115_2234] AS [Regulated Excluded Code_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_115_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_60_EN] AS [Country] ON [Country].ID = T.[uda_115_2231]
    AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_116_EN] AS [Part 7 Transferring Status] ON [Part 7 Transferring Status].ID = T.[uda_115_2232]
    AND [Part 7 Transferring Status].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Regulated Excluded Code] ON [Regulated Excluded Code].ID = T.[uda_115_2234]
    AND [Regulated Excluded Code].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
