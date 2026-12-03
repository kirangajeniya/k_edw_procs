CREATE VIEW mdm.[TOBA]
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
    ,[Broker Legal Entity].Code AS [Broker Legal Entity_Code]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity_Name]
    ,T.[uda_95_1790] AS [Broker Legal Entity_ID]
    ,[AW Legal Entity].Code AS [AW Legal Entity_Code]
    ,[AW Legal Entity].Name AS [AW Legal Entity_Name]
    ,T.[uda_95_1791] AS [AW Legal Entity_ID]
    ,[TOBA Type].Code AS [TOBA Type_Code]
    ,[TOBA Type].Name AS [TOBA Type_Name]
    ,T.[uda_95_1792] AS [TOBA Type_ID]
    ,T.[uda_95_1793] AS [TOBA Start Date]
    ,T.[uda_95_1794] AS [TOBA End Date]
    ,T.[uda_95_1795] AS [Premium Limit]
    ,T.[uda_95_1796] AS [Comments]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_95_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_93_EN] AS [Broker Legal Entity] ON [Broker Legal Entity].ID = T.[uda_95_1790]
    AND [Broker Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_94_EN] AS [AW Legal Entity] ON [AW Legal Entity].ID = T.[uda_95_1791]
    AND [AW Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_96_EN] AS [TOBA Type] ON [TOBA Type].ID = T.[uda_95_1792]
    AND [TOBA Type].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
