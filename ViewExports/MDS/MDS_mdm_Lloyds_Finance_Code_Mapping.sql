CREATE VIEW mdm.[Lloyds_Finance_Code_Mapping]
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
    ,T.[uda_52_1007] AS [Year Of Account_ID]
    ,[Department].Code AS [Department_Code]
    ,[Department].Name AS [Department_Name]
    ,T.[uda_52_1008] AS [Department_ID]
    ,[Line of Business].Code AS [Line of Business_Code]
    ,[Line of Business].Name AS [Line of Business_Name]
    ,T.[uda_52_1009] AS [Line of Business_ID]
    ,[Product].Code AS [Product_Code]
    ,[Product].Name AS [Product_Name]
    ,T.[uda_52_1010] AS [Product_ID]
    ,[Class of Business].Code AS [Class of Business_Code]
    ,[Class of Business].Name AS [Class of Business_Name]
    ,T.[uda_52_1011] AS [Class of Business_ID]
    ,[T2 Line Of Business].Code AS [T2 Line Of Business_Code]
    ,[T2 Line Of Business].Name AS [T2 Line Of Business_Name]
    ,T.[uda_52_1012] AS [T2 Line Of Business_ID]
    ,[T9 Property Casualty Split].Code AS [T9 Property Casualty Split_Code]
    ,[T9 Property Casualty Split].Name AS [T9 Property Casualty Split_Name]
    ,T.[uda_52_1013] AS [T9 Property Casualty Split_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_52_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account] ON [Year Of Account].ID = T.[uda_52_1007]
    AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department] ON [Department].ID = T.[uda_52_1008]
    AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business] ON [Line of Business].ID = T.[uda_52_1009]
    AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_56_EN] AS [Product] ON [Product].ID = T.[uda_52_1010]
    AND [Product].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class of Business] ON [Class of Business].ID = T.[uda_52_1011]
    AND [Class of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_24_EN] AS [T2 Line Of Business] ON [T2 Line Of Business].ID = T.[uda_52_1012]
    AND [T2 Line Of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [T9 Property Casualty Split] ON [T9 Property Casualty Split].ID = T.[uda_52_1013]
    AND [T9 Property Casualty Split].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
