CREATE VIEW mdm.[Participant]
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
    ,[AM Best].Code AS [AM Best_Code]
    ,[AM Best].Name AS [AM Best_Name]
    ,T.[uda_16_1699] AS [AM Best_ID]
    ,[Participant Group].Code AS [Participant Group_Code]
    ,[Participant Group].Name AS [Participant Group_Name]
    ,T.[uda_16_1700] AS [Participant Group_ID]
    ,[AM Best ICR].Code AS [AM Best ICR_Code]
    ,[AM Best ICR].Name AS [AM Best ICR_Name]
    ,T.[uda_16_2326] AS [AM Best ICR_ID]
    ,[Security Group].Code AS [Security Group_Code]
    ,[Security Group].Name AS [Security Group_Name]
    ,T.[uda_16_1701] AS [Security Group_ID]
    ,[Standard Poor].Code AS [Standard Poor_Code]
    ,[Standard Poor].Name AS [Standard Poor_Name]
    ,T.[uda_16_1702] AS [Standard Poor_ID]
    ,[Conformed Name].Code AS [Conformed Name_Code]
    ,[Conformed Name].Name AS [Conformed Name_Name]
    ,T.[uda_16_1703] AS [Conformed Name_ID]
    ,[Legal Name].Code AS [Legal Name_Code]
    ,[Legal Name].Name AS [Legal Name_Name]
    ,T.[uda_16_1704] AS [Legal Name_ID]
    ,T.[uda_16_1816] AS [FFHID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_16_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_11_EN] AS [AM Best] ON [AM Best].ID = T.[uda_16_1699]
    AND [AM Best].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Participant Group] ON [Participant Group].ID = T.[uda_16_1700]
    AND [Participant Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_120_EN] AS [AM Best ICR] ON [AM Best ICR].ID = T.[uda_16_2326]
    AND [AM Best ICR].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Security Group] ON [Security Group].ID = T.[uda_16_1701]
    AND [Security Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [Standard Poor] ON [Standard Poor].ID = T.[uda_16_1702]
    AND [Standard Poor].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Conformed Name] ON [Conformed Name].ID = T.[uda_16_1703]
    AND [Conformed Name].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Legal Name] ON [Legal Name].ID = T.[uda_16_1704]
    AND [Legal Name].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
