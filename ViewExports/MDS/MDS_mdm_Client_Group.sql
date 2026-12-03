CREATE VIEW mdm.[Client_Group]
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
    ,T.[uda_141_2837] AS [External ID]
    ,T.[uda_141_2838] AS [City]
    ,[State].Code AS [State_Code]
    ,[State].Name AS [State_Name]
    ,T.[uda_141_2839] AS [State_ID]
    ,[Country].Code AS [Country_Code]
    ,[Country].Name AS [Country_Name]
    ,T.[uda_141_2840] AS [Country_ID]
    ,[Region].Code AS [Region_Code]
    ,[Region].Name AS [Region_Name]
    ,T.[uda_141_2841] AS [Region_ID]
    ,T.[uda_141_2842] AS [NAIC Industry Code]
    ,[Organization Type].Code AS [Organization Type_Code]
    ,[Organization Type].Name AS [Organization Type_Name]
    ,T.[uda_141_2843] AS [Organization Type_ID]
    ,T.[uda_141_2844] AS [Market Cap USD]
    ,T.[uda_141_2845] AS [Annual Revenue USD]
    ,T.[uda_141_2846] AS [Employee Count]
    ,T.[uda_141_2847] AS [Assets USD]
    ,T.[uda_141_2848] AS [Website]
    ,T.[uda_141_2849] AS [Year Founded]
    ,[D&B Payment Score].Code AS [D&B Payment Score_Code]
    ,[D&B Payment Score].Name AS [D&B Payment Score_Name]
    ,T.[uda_141_2850] AS [D&B Payment Score_ID]
    ,T.[uda_141_2851] AS [External Data Source]
    ,T.[uda_141_2852] AS [Extraction Date]
    ,T.[uda_141_2853] AS [Comments]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_141_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_132_EN] AS [State] ON [State].ID = T.[uda_141_2839]
    AND [State].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_130_EN] AS [Country] ON [Country].ID = T.[uda_141_2840]
    AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_131_EN] AS [Region] ON [Region].ID = T.[uda_141_2841]
    AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_134_EN] AS [Organization Type] ON [Organization Type].ID = T.[uda_141_2843]
    AND [Organization Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_142_EN] AS [D&B Payment Score] ON [D&B Payment Score].ID = T.[uda_141_2850]
    AND [D&B Payment Score].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.ID = 2
    AND T.Status_ID = 1;
