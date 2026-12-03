
CREATE VIEW mdm.[viw_SYSTEM_2_15_CHILDATTRIBUTES]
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
    , T.[uda_15_508] AS [Participant.ID]
    ,[Participant].MUID AS [Participant.MUID]
    ,[Participant].Name AS [Participant.Name]
    ,T.[uda_15_509] AS [Share]
FROM mdm.[tbl_2_15_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_16_EN] AS [Participant]
    ON [Participant].ID = T.[uda_15_508] AND [Participant].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
