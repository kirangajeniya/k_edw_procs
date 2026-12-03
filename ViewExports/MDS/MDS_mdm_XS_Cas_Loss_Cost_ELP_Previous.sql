CREATE VIEW mdm.[XS_Cas_Loss_Cost_ELP_Previous]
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
    ,[PO_Homogeneity].Code AS [PO_Homogeneity_Code]
    ,[PO_Homogeneity].Name AS [PO_Homogeneity_Name]
    ,T.[uda_153_3197] AS [PO_Homogeneity_ID]
    ,[PO_Reliability].Code AS [PO_Reliability_Code]
    ,[PO_Reliability].Name AS [PO_Reliability_Name]
    ,T.[uda_153_3198] AS [PO_Reliability_ID]
    ,T.[uda_153_3199] AS [PO_ELP]
    ,[Prod_Homogeneity].Code AS [Prod_Homogeneity_Code]
    ,[Prod_Homogeneity].Name AS [Prod_Homogeneity_Name]
    ,T.[uda_153_3200] AS [Prod_Homogeneity_ID]
    ,[Prod_Reliability].Code AS [Prod_Reliability_Code]
    ,[Prod_Reliability].Name AS [Prod_Reliability_Name]
    ,T.[uda_153_3201] AS [Prod_Reliability_ID]
    ,T.[uda_153_3202] AS [Prod_ELP]
    ,[Class].Code AS [Class_Code]
    ,[Class].Name AS [Class_Name]
    ,T.[uda_153_3203] AS [Class_ID]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_5_153_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_5_155_EN] AS [PO_Homogeneity] ON [PO_Homogeneity].ID = T.[uda_153_3197]
    AND [PO_Homogeneity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_158_EN] AS [PO_Reliability] ON [PO_Reliability].ID = T.[uda_153_3198]
    AND [PO_Reliability].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_155_EN] AS [Prod_Homogeneity] ON [Prod_Homogeneity].ID = T.[uda_153_3200]
    AND [Prod_Homogeneity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_158_EN] AS [Prod_Reliability] ON [Prod_Reliability].ID = T.[uda_153_3201]
    AND [Prod_Reliability].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class] ON [Class].ID = T.[uda_153_3203]
    AND [Class].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 7
    AND T.Status_ID = 1;
