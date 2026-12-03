
CREATE VIEW mdm.[viw_SYSTEM_2_56_CHILDATTRIBUTES]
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
    ,[Product Group].Code AS [Product Group]
    , T.[uda_56_1415] AS [Product Group.ID]
    ,[Product Group].MUID AS [Product Group.MUID]
    ,[Product Group].Name AS [Product Group.Name]
FROM mdm.[tbl_2_56_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_77_EN] AS [Product Group]
    ON [Product Group].ID = T.[uda_56_1415] AND [Product Group].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
