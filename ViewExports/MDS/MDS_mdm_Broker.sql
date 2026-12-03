CREATE VIEW mdm.[Broker]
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
    ,[Broker Group].Code AS [Broker Group_Code]
    ,[Broker Group].Name AS [Broker Group_Name]
    ,T.[uda_31_636] AS [Broker Group_ID]
    ,[Region].Code AS [Region_Code]
    ,[Region].Name AS [Region_Name]
    ,T.[uda_31_637] AS [Region_ID]
    ,[Broker Type].Code AS [Broker Type_Code]
    ,[Broker Type].Name AS [Broker Type_Name]
    ,T.[uda_31_638] AS [Broker Type_ID]
    ,T.[uda_31_992] AS [Lloyds 8000 Code]
    ,[Broker Legal Entity].Code AS [Broker Legal Entity_Code]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity_Name]
    ,T.[uda_31_1788] AS [Broker Legal Entity_ID]
    ,T.[uda_31_2100] AS [Address Street]
    ,T.[uda_31_2101] AS [Address Suburb]
    ,T.[uda_31_2102] AS [Address State]
    ,T.[uda_31_2103] AS [Address Postal Code]
    ,[Country].Code AS [Country_Code]
    ,[Country].Name AS [Country_Name]
    ,T.[uda_31_2104] AS [Country_ID]
    ,T.[uda_31_2105] AS [Account Name]
    ,[Account Type].Code AS [Account Type_Code]
    ,[Account Type].Name AS [Account Type_Name]
    ,T.[uda_31_2106] AS [Account Type_ID]
    ,[Fairfax Parent Group].Code AS [Fairfax Parent Group_Code]
    ,[Fairfax Parent Group].Name AS [Fairfax Parent Group_Name]
    ,T.[uda_31_2425] AS [Fairfax Parent Group_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_31_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_32_EN] AS [Broker Group] ON [Broker Group].ID = T.[uda_31_636]
    AND [Broker Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_35_EN] AS [Region] ON [Region].ID = T.[uda_31_637]
    AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_33_EN] AS [Broker Type] ON [Broker Type].ID = T.[uda_31_638]
    AND [Broker Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_93_EN] AS [Broker Legal Entity] ON [Broker Legal Entity].ID = T.[uda_31_1788]
    AND [Broker Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_60_EN] AS [Country] ON [Country].ID = T.[uda_31_2104]
    AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_109_EN] AS [Account Type] ON [Account Type].ID = T.[uda_31_2106]
    AND [Account Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_125_EN] AS [Fairfax Parent Group] ON [Fairfax Parent Group].ID = T.[uda_31_2425]
    AND [Fairfax Parent Group].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
