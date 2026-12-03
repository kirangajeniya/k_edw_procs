
CREATE VIEW mdm.[viw_SYSTEM_2_148_CHILDATTRIBUTES]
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
    ,T.[uda_148_2974] AS [Quarter]
    ,[Currency].Code AS [Currency]
    , T.[uda_148_2975] AS [Currency.ID]
    ,[Currency].MUID AS [Currency.MUID]
    ,[Currency].Name AS [Currency.Name]
    ,T.[uda_148_2976] AS [Period End]
    ,T.[uda_148_2977] AS [Average]
FROM mdm.[tbl_2_148_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency]
    ON [Currency].ID = T.[uda_148_2975] AND [Currency].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
