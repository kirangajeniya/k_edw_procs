
CREATE VIEW mdm.[viw_SYSTEM_2_123_CHILDATTRIBUTES]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ValidationStatus_ID
    ,T.ChangeTrackingMask
    ,T.LastChgTS
    --Auditing columns (Creation)
    ,T.EnterDTM
    ,T.EnterUserID
    ,eu.[UserName] AS EnterUserName
    ,eu.MUID AS EnterUserMuid

    --Auditing columns (Updates)
    ,T.LastChgDTM
    ,T.LastChgUserID
    ,lcu.[UserName] AS LastChgUserName
    ,lcu.MUID AS LastChgUserMuid

    --Custom attributes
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
FROM mdm.[tbl_2_123_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
