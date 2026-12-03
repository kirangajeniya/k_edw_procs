
CREATE VIEW mdm.[viw_SYSTEM_2_17_CHILDATTRIBUTES]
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
    ,[Participant].Code AS [Participant]
    , T.[uda_17_510] AS [Participant.ID]
    ,[Participant].MUID AS [Participant.MUID]
    ,[Participant].Name AS [Participant.Name]
    ,[Credit Rating Sub Rating].Code AS [Credit Rating Sub Rating]
    , T.[uda_17_511] AS [Credit Rating Sub Rating.ID]
    ,[Credit Rating Sub Rating].MUID AS [Credit Rating Sub Rating.MUID]
    ,[Credit Rating Sub Rating].Name AS [Credit Rating Sub Rating.Name]
FROM mdm.[tbl_2_17_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_16_EN] AS [Participant]
    ON [Participant].ID = T.[uda_17_510] AND [Participant].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [Credit Rating Sub Rating]
    ON [Credit Rating Sub Rating].ID = T.[uda_17_511] AND [Credit Rating Sub Rating].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
