CREATE VIEW mdm.[LegalEntity_Address]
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
    ,T.[uda_123_2396] AS [LegalEntity_Name]
    ,T.[uda_123_2397] AS [LegalEntity_Address_Line_1]
    ,T.[uda_123_2398] AS [LegalEntity_Address_Line_2]
    ,T.[uda_123_2399] AS [LegalEntity_Address_Line_3]
    ,T.[uda_123_2400] AS [LegalEntity_Address_City]
    ,T.[uda_123_2401] AS [LegalEntity_Address_State]
    ,T.[uda_123_2402] AS [LegalEntity_Address_Zip]
    ,T.[uda_123_2403] AS [LegalEntity_Country]
    ,T.[uda_123_2404] AS [LegalEntity_Telephone_No]
    ,T.[uda_123_2405] AS [LegalEntity_Fax_No]
    ,T.[uda_123_2406] AS [LegalEntity_Email]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_123_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.ID = 2
    AND T.Status_ID = 1;
