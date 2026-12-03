
CREATE VIEW mdm.[viw_SYSTEM_3_103_CHILDATTRIBUTES]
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
    ,[Schedule].Code AS [Schedule]
    , T.[uda_103_1957] AS [Schedule.ID]
    ,[Schedule].MUID AS [Schedule.MUID]
    ,[Schedule].Name AS [Schedule.Name]
    ,T.[uda_103_1958] AS [Policy Number]
    ,T.[uda_103_1959] AS [Recipient List]
    ,T.[uda_103_1960] AS [CC List]
    ,[Type].Code AS [Type]
    , T.[uda_103_1961] AS [Type.ID]
    ,[Type].MUID AS [Type.MUID]
    ,[Type].Name AS [Type.Name]
    ,T.[uda_103_1962] AS [Notes]
FROM mdm.[tbl_3_103_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_3_104_EN] AS [Schedule]
    ON [Schedule].ID = T.[uda_103_1957] AND [Schedule].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_3_105_EN] AS [Type]
    ON [Type].ID = T.[uda_103_1961] AND [Type].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
