CREATE VIEW mdm.[coverholder]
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
    ,T.[uda_67_1241] AS [PIN]
    ,T.[uda_67_1242] AS [Address]
    ,T.[uda_67_1243] AS [Country]
    ,T.[uda_67_1248] AS [Accounting Period To]
    ,T.[uda_67_1249] AS [Accounts Review]
    ,T.[uda_67_1246] AS [Annual Compliance]
    ,T.[uda_67_1244] AS [Professional Indemnity]
    ,T.[uda_67_1251] AS [Anti-Corruption Cert]
    ,T.[uda_67_1255] AS [Audit]
    ,T.[uda_67_1250] AS [Mid-Term Review]
    ,[Accounts Rating].Code AS [Accounts Rating_Code]
    ,[Accounts Rating].Name AS [Accounts Rating_Name]
    ,T.[uda_67_1597] AS [Accounts Rating_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_67_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_86_EN] AS [Accounts Rating] ON [Accounts Rating].ID = T.[uda_67_1597]
    AND [Accounts Rating].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
