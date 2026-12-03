CREATE VIEW mdm.[Technical_Provisions_Variable]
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
    ,[Distribution Channel].Code AS [Distribution Channel_Code]
    ,[Distribution Channel].Name AS [Distribution Channel_Name]
    ,T.[uda_28_530] AS [Distribution Channel_ID]
    ,[Class of Business].Code AS [Class of Business_Code]
    ,[Class of Business].Name AS [Class of Business_Name]
    ,T.[uda_28_531] AS [Class of Business_ID]
    ,[T2 Line of Business].Code AS [T2 Line of Business_Code]
    ,[T2 Line of Business].Name AS [T2 Line of Business_Name]
    ,T.[uda_28_532] AS [T2 Line of Business_ID]
    ,[Year of Account].Code AS [Year of Account_Code]
    ,[Year of Account].Name AS [Year of Account_Name]
    ,T.[uda_28_533] AS [Year of Account_ID]
    ,T.[uda_28_535] AS [Gross Ultimate Loss Ratio]
    ,T.[uda_28_536] AS [ULAE Percent]
    ,T.[uda_28_534] AS [Paid ULAE Percent]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_28_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_13_EN] AS [Distribution Channel] ON [Distribution Channel].ID = T.[uda_28_530]
    AND [Distribution Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class of Business] ON [Class of Business].ID = T.[uda_28_531]
    AND [Class of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_24_EN] AS [T2 Line of Business] ON [T2 Line of Business].ID = T.[uda_28_532]
    AND [T2 Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year of Account] ON [Year of Account].ID = T.[uda_28_533]
    AND [Year of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
