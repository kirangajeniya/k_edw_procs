CREATE VIEW mdm.[Ceding_Company]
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
    ,[FairFaxAbbrv].Code AS [FairFaxAbbrv_Code]
    ,[FairFaxAbbrv].Name AS [FairFaxAbbrv_Name]
    ,T.[uda_98_1849] AS [FairFaxAbbrv_ID]
    ,[Reviewed].Code AS [Reviewed_Code]
    ,[Reviewed].Name AS [Reviewed_Name]
    ,T.[uda_98_2030] AS [Reviewed_ID]
    ,[FIRV Related].Code AS [FIRV Related_Code]
    ,[FIRV Related].Name AS [FIRV Related_Name]
    ,T.[uda_98_2179] AS [FIRV Related_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_98_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_99_EN] AS [FairFaxAbbrv] ON [FairFaxAbbrv].ID = T.[uda_98_1849]
    AND [FairFaxAbbrv].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Reviewed] ON [Reviewed].ID = T.[uda_98_2030]
    AND [Reviewed].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [FIRV Related] ON [FIRV Related].ID = T.[uda_98_2179]
    AND [FIRV Related].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
