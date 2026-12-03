
CREATE VIEW mdm.[viw_SYSTEM_5_159_CHILDATTRIBUTES]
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
    ,T.[uda_159_3211] AS [State]
    ,T.[uda_159_3212] AS [FilingID]
    ,T.[uda_159_3213] AS [EffectiveDate]
    ,T.[uda_159_3214] AS [ExpirationDate]
    ,T.[uda_159_3215] AS [ReleaseDate]
    ,T.[uda_159_3216] AS [Ntm]
    ,T.[uda_159_3217] AS [AWAC_EffectiveDate]
    ,T.[uda_159_3218] AS [AWAC_ExpirationDate]
FROM mdm.[tbl_5_159_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
