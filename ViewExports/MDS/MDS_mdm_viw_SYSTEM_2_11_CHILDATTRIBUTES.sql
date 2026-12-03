
CREATE VIEW mdm.[viw_SYSTEM_2_11_CHILDATTRIBUTES]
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
    ,[Credit Rating].Code AS [Credit Rating]
    , T.[uda_11_503] AS [Credit Rating.ID]
    ,[Credit Rating].MUID AS [Credit Rating.MUID]
    ,[Credit Rating].Name AS [Credit Rating.Name]
FROM mdm.[tbl_2_11_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_10_EN] AS [Credit Rating]
    ON [Credit Rating].ID = T.[uda_11_503] AND [Credit Rating].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
