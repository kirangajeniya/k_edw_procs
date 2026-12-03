CREATE VIEW mdm.[Assured_History]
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
    ,T.[uda_140_2826] AS [Assured Code]
    ,T.[uda_140_2827] AS [Assured Legal Name]
    ,[Assured Client].Code AS [Assured Client_Code]
    ,[Assured Client].Name AS [Assured Client_Name]
    ,T.[uda_140_2828] AS [Assured Client_ID]
    ,[Domestic Parent].Code AS [Domestic Parent_Code]
    ,[Domestic Parent].Name AS [Domestic Parent_Name]
    ,T.[uda_140_2829] AS [Domestic Parent_ID]
    ,[Global Parent].Code AS [Global Parent_Code]
    ,[Global Parent].Name AS [Global Parent_Name]
    ,T.[uda_140_2830] AS [Global Parent_ID]
    ,[Project Policy].Code AS [Project Policy_Code]
    ,[Project Policy].Name AS [Project Policy_Name]
    ,T.[uda_140_2831] AS [Project Policy_ID]
    ,[Project Related Party].Code AS [Project Related Party_Code]
    ,[Project Related Party].Name AS [Project Related Party_Name]
    ,T.[uda_140_2832] AS [Project Related Party_ID]
    ,T.[uda_140_2833] AS [Client Group Reporting Name]
    ,T.[uda_140_2834] AS [Start Date]
    ,T.[uda_140_2835] AS [End Date]
    ,T.[uda_140_2836] AS [Change Description]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_140_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_141_EN] AS [Assured Client] ON [Assured Client].ID = T.[uda_140_2828]
    AND [Assured Client].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Domestic Parent] ON [Domestic Parent].ID = T.[uda_140_2829]
    AND [Domestic Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Global Parent] ON [Global Parent].ID = T.[uda_140_2830]
    AND [Global Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Project Policy] ON [Project Policy].ID = T.[uda_140_2831]
    AND [Project Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Project Related Party] ON [Project Related Party].ID = T.[uda_140_2832]
    AND [Project Related Party].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.ID = 2
    AND T.Status_ID = 1;
