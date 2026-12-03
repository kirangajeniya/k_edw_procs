
CREATE VIEW mdm.[viw_SYSTEM_2_44_CHILDATTRIBUTES]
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
    ,[Claim Team Manager].Code AS [Claim Team Manager]
    , T.[uda_44_2980] AS [Claim Team Manager.ID]
    ,[Claim Team Manager].MUID AS [Claim Team Manager.MUID]
    ,[Claim Team Manager].Name AS [Claim Team Manager.Name]
FROM mdm.[tbl_2_44_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_43_EN] AS [Claim Team Manager]
    ON [Claim Team Manager].ID = T.[uda_44_2980] AND [Claim Team Manager].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
