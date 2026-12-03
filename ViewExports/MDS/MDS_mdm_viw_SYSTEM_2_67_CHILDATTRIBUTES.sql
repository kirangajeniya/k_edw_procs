
CREATE VIEW mdm.[viw_SYSTEM_2_67_CHILDATTRIBUTES]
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
    ,T.[uda_67_1241] AS [PIN]
    ,T.[uda_67_1242] AS [Address]
    ,T.[uda_67_1243] AS [Country]
    ,T.[uda_67_1248] AS [Accounting Period To]
    ,T.[uda_67_1249] AS [Accounts Review]
    ,T.[uda_67_1246] AS [Annual Compliance]
    ,T.[uda_67_1244] AS [Professional Indemnity]
    ,T.[uda_67_1251] AS [Anti-Corruption Cert]
    ,T.[uda_67_1255] AS [Audit]
    ,T.[uda_67_1250] AS [Mid-Term Review]
    ,[Accounts Rating].Code AS [Accounts Rating]
    , T.[uda_67_1597] AS [Accounts Rating.ID]
    ,[Accounts Rating].MUID AS [Accounts Rating.MUID]
    ,[Accounts Rating].Name AS [Accounts Rating.Name]
FROM mdm.[tbl_2_67_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_86_EN] AS [Accounts Rating]
    ON [Accounts Rating].ID = T.[uda_67_1597] AND [Accounts Rating].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
