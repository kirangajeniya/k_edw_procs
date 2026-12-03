CREATE VIEW mdm.[XS_Cas_ILF_Previous]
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
    ,[State].Code AS [State_Code]
    ,[State].Name AS [State_Name]
    ,T.[uda_149_3030] AS [State_ID]
    ,T.[uda_149_3031] AS [State_Filing_Sequence]
    ,T.[uda_149_3032] AS [Per_Occurrence_Limit]
    ,T.[uda_149_3033] AS [Aggregate_Limit]
    ,T.[uda_149_3034] AS [PremOps_1_ILF]
    ,T.[uda_149_3035] AS [PremOps_2_ILF]
    ,T.[uda_149_3036] AS [PremOps_3_ILF]
    ,T.[uda_149_3037] AS [Products_1_ILF]
    ,T.[uda_149_3038] AS [Products_2_ILF]
    ,T.[uda_149_3039] AS [Products_3_ILF]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_4_149_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_4_150_EN] AS [State] ON [State].ID = T.[uda_149_3030]
    AND [State].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 5
    AND T.Status_ID = 1;
