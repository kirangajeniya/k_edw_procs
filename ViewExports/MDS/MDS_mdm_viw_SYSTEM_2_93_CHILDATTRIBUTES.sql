
CREATE VIEW mdm.[viw_SYSTEM_2_93_CHILDATTRIBUTES]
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
    ,[Broker Group].Code AS [Broker Group]
    , T.[uda_93_1789] AS [Broker Group.ID]
    ,[Broker Group].MUID AS [Broker Group.MUID]
    ,[Broker Group].Name AS [Broker Group.Name]
FROM mdm.[tbl_2_93_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_32_EN] AS [Broker Group]
    ON [Broker Group].ID = T.[uda_93_1789] AND [Broker Group].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
