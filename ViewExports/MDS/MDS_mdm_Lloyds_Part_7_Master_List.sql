CREATE VIEW mdm.[Lloyds_Part_7_Master_List]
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
    ,T.[uda_119_2292] AS [UMR]
    ,T.[uda_119_2293] AS [OrigSgngDate]
    ,T.[uda_119_2294] AS [OrigSgngNmbr]
    ,T.[uda_119_2295] AS [TransStatus]
    ,T.[uda_119_2296] AS [InsuranceType]
    ,T.[uda_119_2297] AS [RiskCtryCode]
    ,T.[uda_119_2298] AS [InsdDomCtryCode]
    ,T.[uda_119_2299] AS [BrkrName]
    ,T.[uda_119_2300] AS [FILCode]
    ,T.[uda_119_2301] AS [BRKRPOLREF]
    ,T.[uda_119_2302] AS [CarrierRef]
    ,T.[uda_119_2303] AS [MethodOfPlacement]
    ,T.[uda_119_2304] AS [CoverholderName]
    ,T.[uda_119_2305] AS [CoverholderPIN]
    ,T.[uda_119_2306] AS [SvcCoInd]
    ,T.[uda_119_2307] AS [DataSource]
    ,T.[uda_119_2308] AS [LeadFollow]
    ,T.[uda_119_2309] AS [OrigSynd]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_119_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
