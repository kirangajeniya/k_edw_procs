
CREATE VIEW mdm.[viw_SYSTEM_2_9_CHILDATTRIBUTES]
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
    ,[T9 Property Casualty Split].Code AS [T9 Property Casualty Split]
    , T.[uda_9_500] AS [T9 Property Casualty Split.ID]
    ,[T9 Property Casualty Split].MUID AS [T9 Property Casualty Split.MUID]
    ,[T9 Property Casualty Split].Name AS [T9 Property Casualty Split.Name]
    ,[Tail].Code AS [Tail]
    , T.[uda_9_501] AS [Tail.ID]
    ,[Tail].MUID AS [Tail.MUID]
    ,[Tail].Name AS [Tail.Name]
FROM mdm.[tbl_2_9_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [T9 Property Casualty Split]
    ON [T9 Property Casualty Split].ID = T.[uda_9_500] AND [T9 Property Casualty Split].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_26_EN] AS [Tail]
    ON [Tail].ID = T.[uda_9_501] AND [Tail].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
