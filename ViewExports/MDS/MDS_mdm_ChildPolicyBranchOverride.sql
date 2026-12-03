CREATE VIEW mdm.[ChildPolicyBranchOverride]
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
    ,[Master Policy].Code AS [Master Policy_Code]
    ,[Master Policy].Name AS [Master Policy_Name]
    ,T.[uda_102_1906] AS [Master Policy_ID]
    ,[Branch].Code AS [Branch_Code]
    ,[Branch].Name AS [Branch_Name]
    ,T.[uda_102_1907] AS [Branch_ID]
    ,T.[uda_102_1908] AS [Comments]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_102_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_68_EN] AS [Master Policy] ON [Master Policy].ID = T.[uda_102_1906]
    AND [Master Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_45_EN] AS [Branch] ON [Branch].ID = T.[uda_102_1907]
    AND [Branch].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.ID = 2
    AND T.Status_ID = 1;
