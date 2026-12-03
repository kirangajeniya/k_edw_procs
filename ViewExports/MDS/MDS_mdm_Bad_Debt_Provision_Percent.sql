CREATE VIEW mdm.[Bad_Debt_Provision_Percent]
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
    ,[Credit Rating].Code AS [Credit Rating_Code]
    ,[Credit Rating].Name AS [Credit Rating_Name]
    ,T.[uda_6_491] AS [Credit Rating_ID]
    ,[Tail].Code AS [Tail_Code]
    ,[Tail].Name AS [Tail_Name]
    ,T.[uda_6_492] AS [Tail_ID]
    ,T.[uda_6_493] AS [Bad Debt Provision Percent]
    ,[Jurisdiction].Code AS [Jurisdiction_Code]
    ,[Jurisdiction].Name AS [Jurisdiction_Name]
    ,T.[uda_6_1414] AS [Jurisdiction_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_6_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_10_EN] AS [Credit Rating] ON [Credit Rating].ID = T.[uda_6_491]
    AND [Credit Rating].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_26_EN] AS [Tail] ON [Tail].ID = T.[uda_6_492]
    AND [Tail].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction] ON [Jurisdiction].ID = T.[uda_6_1414]
    AND [Jurisdiction].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
