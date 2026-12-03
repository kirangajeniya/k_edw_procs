
CREATE VIEW mdm.[viw_SYSTEM_5_156_CHILDATTRIBUTES]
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
    ,[StateFiling].Code AS [StateFiling]
    , T.[uda_156_3204] AS [StateFiling.ID]
    ,[StateFiling].MUID AS [StateFiling.MUID]
    ,[StateFiling].Name AS [StateFiling.Name]
    ,[Class].Code AS [Class]
    , T.[uda_156_3205] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
    ,[Territory].Code AS [Territory]
    , T.[uda_156_3206] AS [Territory.ID]
    ,[Territory].MUID AS [Territory.MUID]
    ,[Territory].Name AS [Territory.Name]
    ,T.[uda_156_3207] AS [LossCost]
FROM mdm.[tbl_5_156_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_5_159_EN] AS [StateFiling]
    ON [StateFiling].ID = T.[uda_156_3204] AND [StateFiling].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class]
    ON [Class].ID = T.[uda_156_3205] AND [Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_160_EN] AS [Territory]
    ON [Territory].ID = T.[uda_156_3206] AND [Territory].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
