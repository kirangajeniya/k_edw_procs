
CREATE VIEW mdm.[viw_SYSTEM_2_91_CHILDATTRIBUTES]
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
    ,[FairFaxAbbrv].Code AS [FairFaxAbbrv]
    , T.[uda_91_1850] AS [FairFaxAbbrv.ID]
    ,[FairFaxAbbrv].MUID AS [FairFaxAbbrv.MUID]
    ,[FairFaxAbbrv].Name AS [FairFaxAbbrv.Name]
FROM mdm.[tbl_2_91_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_99_EN] AS [FairFaxAbbrv]
    ON [FairFaxAbbrv].ID = T.[uda_91_1850] AND [FairFaxAbbrv].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
