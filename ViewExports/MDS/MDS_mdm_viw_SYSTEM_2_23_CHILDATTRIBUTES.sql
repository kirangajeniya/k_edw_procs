
CREATE VIEW mdm.[viw_SYSTEM_2_23_CHILDATTRIBUTES]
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
    ,T.[uda_23_520] AS [Technical]
    ,[QMA Category].Code AS [QMA Category]
    , T.[uda_23_521] AS [QMA Category.ID]
    ,[QMA Category].MUID AS [QMA Category.MUID]
    ,[QMA Category].Name AS [QMA Category.Name]
    ,T.[uda_23_1363] AS [Type]
    ,[Measure Type].Code AS [Measure Type]
    , T.[uda_23_1364] AS [Measure Type.ID]
    ,[Measure Type].MUID AS [Measure Type.MUID]
    ,[Measure Type].Name AS [Measure Type.Name]
    ,T.[uda_23_1870] AS [Subledger Multiplier]
FROM mdm.[tbl_2_23_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_20_EN] AS [QMA Category]
    ON [QMA Category].ID = T.[uda_23_521] AND [QMA Category].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_74_EN] AS [Measure Type]
    ON [Measure Type].ID = T.[uda_23_1364] AND [Measure Type].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
