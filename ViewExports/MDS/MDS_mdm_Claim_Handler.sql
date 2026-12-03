CREATE VIEW mdm.[Claim_Handler]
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
    ,[Claim Team].Code AS [Claim Team_Code]
    ,[Claim Team].Name AS [Claim Team_Name]
    ,T.[uda_43_775] AS [Claim Team_ID]
    ,[Region].Code AS [Region_Code]
    ,[Region].Name AS [Region_Name]
    ,T.[uda_43_776] AS [Region_ID]
    ,T.[uda_43_777] AS [Email]
    ,[Claim Area Handled].Code AS [Claim Area Handled_Code]
    ,[Claim Area Handled].Name AS [Claim Area Handled_Name]
    ,T.[uda_43_778] AS [Claim Area Handled_ID]
    ,[Third Party Administrator].Code AS [Third Party Administrator_Code]
    ,[Third Party Administrator].Name AS [Third Party Administrator_Name]
    ,T.[uda_43_1034] AS [Third Party Administrator_ID]
    ,[Supervisor].Code AS [Supervisor_Code]
    ,[Supervisor].Name AS [Supervisor_Name]
    ,T.[uda_43_1651] AS [Supervisor_ID]
    ,[Is Human].Code AS [Is Human_Code]
    ,[Is Human].Name AS [Is Human_Name]
    ,T.[uda_43_2981] AS [Is Human_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_43_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_44_EN] AS [Claim Team] ON [Claim Team].ID = T.[uda_43_775]
    AND [Claim Team].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_35_EN] AS [Region] ON [Region].ID = T.[uda_43_776]
    AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_42_EN] AS [Claim Area Handled] ON [Claim Area Handled].ID = T.[uda_43_778]
    AND [Claim Area Handled].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_58_EN] AS [Third Party Administrator] ON [Third Party Administrator].ID = T.[uda_43_1034]
    AND [Third Party Administrator].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_43_EN] AS [Supervisor] ON [Supervisor].ID = T.[uda_43_1651]
    AND [Supervisor].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Is Human] ON [Is Human].ID = T.[uda_43_2981]
    AND [Is Human].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
