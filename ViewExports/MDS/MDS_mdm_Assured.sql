CREATE VIEW mdm.[Assured]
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
    ,T.[uda_139_2801] AS [Assured Legal Name]
    ,[Assured Client].Code AS [Assured Client_Code]
    ,[Assured Client].Name AS [Assured Client_Name]
    ,T.[uda_139_2802] AS [Assured Client_ID]
    ,[Domestic Parent].Code AS [Domestic Parent_Code]
    ,[Domestic Parent].Name AS [Domestic Parent_Name]
    ,T.[uda_139_2803] AS [Domestic Parent_ID]
    ,[Global Parent].Code AS [Global Parent_Code]
    ,[Global Parent].Name AS [Global Parent_Name]
    ,T.[uda_139_2804] AS [Global Parent_ID]
    ,[Project Policy].Code AS [Project Policy_Code]
    ,[Project Policy].Name AS [Project Policy_Name]
    ,T.[uda_139_2805] AS [Project Policy_ID]
    ,[Project Related Party].Code AS [Project Related Party_Code]
    ,[Project Related Party].Name AS [Project Related Party_Name]
    ,T.[uda_139_2806] AS [Project Related Party_ID]
    ,T.[uda_139_2807] AS [Client Group Reporting Name]
    ,[Status].Code AS [Status_Code]
    ,[Status].Name AS [Status_Name]
    ,T.[uda_139_2808] AS [Status_ID]
    ,[Reason to Exclude].Code AS [Reason to Exclude_Code]
    ,[Reason to Exclude].Name AS [Reason to Exclude_Name]
    ,T.[uda_139_2809] AS [Reason to Exclude_ID]
    ,T.[uda_139_2810] AS [Start Date]
    ,T.[uda_139_2811] AS [Change Description]
    ,T.[uda_139_2812] AS [Assured Name]
    ,T.[uda_139_2813] AS [Assured D&B]
    ,T.[uda_139_2814] AS [Assured Address Line 1]
    ,T.[uda_139_2815] AS [Assured Address Line 2]
    ,T.[uda_139_2816] AS [Assured Address Line 3]
    ,T.[uda_139_2817] AS [Assured Address Line 4]
    ,T.[uda_139_2818] AS [Assured Address Line 5]
    ,T.[uda_139_2819] AS [Assured Postal Code]
    ,T.[uda_139_2820] AS [Assured State]
    ,T.[uda_139_2821] AS [Assured Country]
    ,T.[uda_139_2822] AS [Assured Region]
    ,T.[uda_139_2823] AS [Assured Phone Number]
    ,T.[uda_139_2824] AS [Assured NAIC Industry Code]
    ,T.[uda_139_2825] AS [Total Premium USD]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_139_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_141_EN] AS [Assured Client] ON [Assured Client].ID = T.[uda_139_2802]
    AND [Assured Client].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Domestic Parent] ON [Domestic Parent].ID = T.[uda_139_2803]
    AND [Domestic Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Global Parent] ON [Global Parent].ID = T.[uda_139_2804]
    AND [Global Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Project Policy] ON [Project Policy].ID = T.[uda_139_2805]
    AND [Project Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Project Related Party] ON [Project Related Party].ID = T.[uda_139_2806]
    AND [Project Related Party].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_143_EN] AS [Status] ON [Status].ID = T.[uda_139_2808]
    AND [Status].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_135_EN] AS [Reason to Exclude] ON [Reason to Exclude].ID = T.[uda_139_2809]
    AND [Reason to Exclude].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.ID = 2
    AND T.Status_ID = 1;
