
CREATE VIEW mdm.[viw_SYSTEM_2_112_CHILDATTRIBUTES]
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
    ,T.[uda_112_2149] AS [Amount Orig]
    ,T.[uda_112_2150] AS [Amount USD]
    ,[Original Currency].Code AS [Original Currency]
    , T.[uda_112_2151] AS [Original Currency.ID]
    ,[Original Currency].MUID AS [Original Currency.MUID]
    ,[Original Currency].Name AS [Original Currency.Name]
    ,T.[uda_112_2152] AS [FX Rate]
FROM mdm.[tbl_2_112_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Original Currency]
    ON [Original Currency].ID = T.[uda_112_2151] AND [Original Currency].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
