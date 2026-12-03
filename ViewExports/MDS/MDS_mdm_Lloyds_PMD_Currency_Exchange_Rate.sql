CREATE VIEW mdm.[Lloyds_PMD_Currency_Exchange_Rate]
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
    ,T.[uda_54_1014] AS [YOA_ID]
    ,T.[uda_54_1015] AS [Exchange Rate]
    ,[Currency From].Code AS [Currency From_Code]
    ,[Currency From].Name AS [Currency From_Name]
    ,T.[uda_54_1016] AS [Currency From_ID]
    ,[Currency To].Code AS [Currency To_Code]
    ,[Currency To].Name AS [Currency To_Name]
    ,T.[uda_54_1017] AS [Currency To_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_54_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA] ON [YOA].ID = T.[uda_54_1014]
    AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency From] ON [Currency From].ID = T.[uda_54_1016]
    AND [Currency From].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency To] ON [Currency To].ID = T.[uda_54_1017]
    AND [Currency To].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
