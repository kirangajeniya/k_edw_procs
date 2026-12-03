CREATE VIEW mdm.[Loss_Run]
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
    ,[Schedule].Code AS [Schedule_Code]
    ,[Schedule].Name AS [Schedule_Name]
    ,T.[uda_103_1957] AS [Schedule_ID]
    ,T.[uda_103_1958] AS [Policy Number]
    ,T.[uda_103_1959] AS [Recipient List]
    ,T.[uda_103_1960] AS [CC List]
    ,[Type].Code AS [Type_Code]
    ,[Type].Name AS [Type_Name]
    ,T.[uda_103_1961] AS [Type_ID]
    ,T.[uda_103_1962] AS [Notes]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_3_103_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_3_104_EN] AS [Schedule] ON [Schedule].ID = T.[uda_103_1957]
    AND [Schedule].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_3_105_EN] AS [Type] ON [Type].ID = T.[uda_103_1961]
    AND [Type].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 3
    AND T.Status_ID = 1;
