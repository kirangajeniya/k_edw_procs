
CREATE VIEW mdm.[viw_SYSTEM_2_36_CHILDATTRIBUTES]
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
    ,[Business Development Area].Code AS [Business Development Area]
    , T.[uda_36_640] AS [Business Development Area.ID]
    ,[Business Development Area].MUID AS [Business Development Area.MUID]
    ,[Business Development Area].Name AS [Business Development Area.Name]
FROM mdm.[tbl_2_36_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_34_EN] AS [Business Development Area]
    ON [Business Development Area].ID = T.[uda_36_640] AND [Business Development Area].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
