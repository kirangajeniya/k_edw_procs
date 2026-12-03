
CREATE VIEW mdm.[viw_SYSTEM_2_65_CHILDATTRIBUTES]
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
    ,T.[uda_65_1187] AS [Forename]
    ,[Office].Code AS [Office]
    , T.[uda_65_1188] AS [Office.ID]
    ,[Office].MUID AS [Office.MUID]
    ,[Office].Name AS [Office.Name]
    ,T.[uda_65_1189] AS [Surname]
    ,T.[uda_65_1542] AS [Date of Departure]
FROM mdm.[tbl_2_65_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_64_EN] AS [Office]
    ON [Office].ID = T.[uda_65_1188] AND [Office].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
