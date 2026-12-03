
CREATE VIEW mdm.[viw_SYSTEM_2_43_CHILDATTRIBUTES]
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
    ,[Claim Team].Code AS [Claim Team]
    , T.[uda_43_775] AS [Claim Team.ID]
    ,[Claim Team].MUID AS [Claim Team.MUID]
    ,[Claim Team].Name AS [Claim Team.Name]
    ,[Region].Code AS [Region]
    , T.[uda_43_776] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
    ,T.[uda_43_777] AS [Email]
    ,[Claim Area Handled].Code AS [Claim Area Handled]
    , T.[uda_43_778] AS [Claim Area Handled.ID]
    ,[Claim Area Handled].MUID AS [Claim Area Handled.MUID]
    ,[Claim Area Handled].Name AS [Claim Area Handled.Name]
    ,[Third Party Administrator].Code AS [Third Party Administrator]
    , T.[uda_43_1034] AS [Third Party Administrator.ID]
    ,[Third Party Administrator].MUID AS [Third Party Administrator.MUID]
    ,[Third Party Administrator].Name AS [Third Party Administrator.Name]
    ,[Supervisor].Code AS [Supervisor]
    , T.[uda_43_1651] AS [Supervisor.ID]
    ,[Supervisor].MUID AS [Supervisor.MUID]
    ,[Supervisor].Name AS [Supervisor.Name]
    ,[Is Human].Code AS [Is Human]
    , T.[uda_43_2981] AS [Is Human.ID]
    ,[Is Human].MUID AS [Is Human.MUID]
    ,[Is Human].Name AS [Is Human.Name]
FROM mdm.[tbl_2_43_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_44_EN] AS [Claim Team]
    ON [Claim Team].ID = T.[uda_43_775] AND [Claim Team].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_35_EN] AS [Region]
    ON [Region].ID = T.[uda_43_776] AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_42_EN] AS [Claim Area Handled]
    ON [Claim Area Handled].ID = T.[uda_43_778] AND [Claim Area Handled].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_58_EN] AS [Third Party Administrator]
    ON [Third Party Administrator].ID = T.[uda_43_1034] AND [Third Party Administrator].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_43_EN] AS [Supervisor]
    ON [Supervisor].ID = T.[uda_43_1651] AND [Supervisor].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Is Human]
    ON [Is Human].ID = T.[uda_43_2981] AND [Is Human].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
