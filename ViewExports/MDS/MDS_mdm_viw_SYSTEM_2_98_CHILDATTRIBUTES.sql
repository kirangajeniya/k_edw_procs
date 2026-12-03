
CREATE VIEW mdm.[viw_SYSTEM_2_98_CHILDATTRIBUTES]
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
    , T.[uda_98_1849] AS [FairFaxAbbrv.ID]
    ,[FairFaxAbbrv].MUID AS [FairFaxAbbrv.MUID]
    ,[FairFaxAbbrv].Name AS [FairFaxAbbrv.Name]
    ,[Reviewed].Code AS [Reviewed]
    , T.[uda_98_2030] AS [Reviewed.ID]
    ,[Reviewed].MUID AS [Reviewed.MUID]
    ,[Reviewed].Name AS [Reviewed.Name]
    ,[FIRV Related].Code AS [FIRV Related]
    , T.[uda_98_2179] AS [FIRV Related.ID]
    ,[FIRV Related].MUID AS [FIRV Related.MUID]
    ,[FIRV Related].Name AS [FIRV Related.Name]
FROM mdm.[tbl_2_98_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_99_EN] AS [FairFaxAbbrv]
    ON [FairFaxAbbrv].ID = T.[uda_98_1849] AND [FairFaxAbbrv].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Reviewed]
    ON [Reviewed].ID = T.[uda_98_2030] AND [Reviewed].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [FIRV Related]
    ON [FIRV Related].ID = T.[uda_98_2179] AND [FIRV Related].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
