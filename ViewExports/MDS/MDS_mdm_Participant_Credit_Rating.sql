CREATE VIEW mdm.[Participant_Credit_Rating]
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
    ,[Participant].Code AS [Participant_Code]
    ,[Participant].Name AS [Participant_Name]
    ,T.[uda_17_510] AS [Participant_ID]
    ,[Credit Rating Sub Rating].Code AS [Credit Rating Sub Rating_Code]
    ,[Credit Rating Sub Rating].Name AS [Credit Rating Sub Rating_Name]
    ,T.[uda_17_511] AS [Credit Rating Sub Rating_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_17_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_16_EN] AS [Participant] ON [Participant].ID = T.[uda_17_510]
    AND [Participant].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [Credit Rating Sub Rating] ON [Credit Rating Sub Rating].ID = T.[uda_17_511]
    AND [Credit Rating Sub Rating].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
