CREATE VIEW mdm.[Credit_Control_Write_Offs]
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
    ,T.[uda_82_1506] AS [Section Reference]
    ,T.[uda_82_1507] AS [Installment Key - Optional]
    ,[Credit Control Write Off Reason].Code AS [Credit Control Write Off Reason_Code]
    ,[Credit Control Write Off Reason].Name AS [Credit Control Write Off Reason_Name]
    ,T.[uda_82_1508] AS [Credit Control Write Off Reason_ID]
    ,T.[uda_82_1509] AS [Comments - Optional]
    ,T.[uda_82_1633] AS [Date Written Off]
    ,T.[uda_82_2153] AS [Write Off CCY Code]
    ,T.[uda_82_2154] AS [Write Off Amount (Original)]
    ,T.[uda_82_2155] AS [Write Off Amount (USD)]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_3_82_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_3_81_EN] AS [Credit Control Write Off Reason] ON [Credit Control Write Off Reason].ID = T.[uda_82_1508]
    AND [Credit Control Write Off Reason].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 3
    AND T.Status_ID = 1;
