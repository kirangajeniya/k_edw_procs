
CREATE VIEW mdm.[viw_SYSTEM_2_77_CHILDATTRIBUTES]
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
    ,[Tail].Code AS [Tail]
    , T.[uda_77_1416] AS [Tail.ID]
    ,[Tail].MUID AS [Tail.MUID]
    ,[Tail].Name AS [Tail.Name]
FROM mdm.[tbl_2_77_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_26_EN] AS [Tail]
    ON [Tail].ID = T.[uda_77_1416] AND [Tail].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
