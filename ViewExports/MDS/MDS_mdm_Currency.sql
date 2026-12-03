CREATE VIEW mdm.[Currency]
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
    ,[Material Currency].Code AS [Material Currency_Code]
    ,[Material Currency].Name AS [Material Currency_Name]
    ,T.[uda_12_504] AS [Material Currency_ID]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality_Code]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality_Name]
    ,T.[uda_12_1437] AS [EIOPA Materiality_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_12_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_12_EN] AS [Material Currency] ON [Material Currency].ID = T.[uda_12_504]
    AND [Material Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality] ON [EIOPA Materiality].ID = T.[uda_12_1437]
    AND [EIOPA Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
