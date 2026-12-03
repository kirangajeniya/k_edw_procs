CREATE VIEW mdm.[Lloyds_COB_Loss_Ratio]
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
    ,[YOA].Code AS [YOA_Code]
    ,[YOA].Name AS [YOA_Name]
    ,T.[uda_51_999] AS [YOA_ID]
    ,[COB].Code AS [COB_Code]
    ,[COB].Name AS [COB_Name]
    ,T.[uda_51_1000] AS [COB_ID]
    ,T.[uda_51_1001] AS [Gross_Gross_Loss_Ratio]
    ,T.[uda_51_1002] AS [Gross_Net_Loss_Ratio]
    ,[Department].Code AS [Department_Code]
    ,[Department].Name AS [Department_Name]
    ,T.[uda_51_1003] AS [Department_ID]
    ,[Product].Code AS [Product_Code]
    ,[Product].Name AS [Product_Name]
    ,T.[uda_51_1004] AS [Product_ID]
    ,[Line of Business].Code AS [Line of Business_Code]
    ,[Line of Business].Name AS [Line of Business_Name]
    ,T.[uda_51_1005] AS [Line of Business_ID]
    ,[Lloyds Planning Class].Code AS [Lloyds Planning Class_Code]
    ,[Lloyds Planning Class].Name AS [Lloyds Planning Class_Name]
    ,T.[uda_51_1006] AS [Lloyds Planning Class_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_51_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA] ON [YOA].ID = T.[uda_51_999]
    AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [COB] ON [COB].ID = T.[uda_51_1000]
    AND [COB].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department] ON [Department].ID = T.[uda_51_1003]
    AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_56_EN] AS [Product] ON [Product].ID = T.[uda_51_1004]
    AND [Product].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business] ON [Line of Business].ID = T.[uda_51_1005]
    AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_53_EN] AS [Lloyds Planning Class] ON [Lloyds Planning Class].ID = T.[uda_51_1006]
    AND [Lloyds Planning Class].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
