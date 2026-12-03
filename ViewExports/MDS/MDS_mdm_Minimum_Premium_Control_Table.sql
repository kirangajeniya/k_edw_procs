CREATE VIEW mdm.[Minimum_Premium_Control_Table]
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
    ,[Active Flag].Code AS [Active Flag_Code]
    ,[Active Flag].Name AS [Active Flag_Name]
    ,T.[uda_111_2142] AS [Active Flag_ID]
    ,T.[uda_111_2143] AS [Ceded Rate]
    ,T.[uda_111_2144] AS [Commission Rate]
    ,[Sub Minimum by Branch Flag].Code AS [Sub Minimum by Branch Flag_Code]
    ,[Sub Minimum by Branch Flag].Name AS [Sub Minimum by Branch Flag_Name]
    ,T.[uda_111_2145] AS [Sub Minimum by Branch Flag_ID]
    ,T.[uda_111_2146] AS [Minimum Premium Ceded Europe]
    ,T.[uda_111_2147] AS [Minimum Premium Ceded Asia]
    ,[Include Manual PREMIUM System Flag].Code AS [Include Manual PREMIUM System Flag_Code]
    ,[Include Manual PREMIUM System Flag].Name AS [Include Manual PREMIUM System Flag_Name]
    ,T.[uda_111_2148] AS [Include Manual PREMIUM System Flag_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_111_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_59_EN] AS [Active Flag] ON [Active Flag].ID = T.[uda_111_2142]
    AND [Active Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Sub Minimum by Branch Flag] ON [Sub Minimum by Branch Flag].ID = T.[uda_111_2145]
    AND [Sub Minimum by Branch Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Include Manual PREMIUM System Flag] ON [Include Manual PREMIUM System Flag].ID = T.[uda_111_2148]
    AND [Include Manual PREMIUM System Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
