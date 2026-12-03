
CREATE VIEW mdm.[viw_SYSTEM_2_95_CHILDATTRIBUTES]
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
    ,[Broker Legal Entity].Code AS [Broker Legal Entity]
    , T.[uda_95_1790] AS [Broker Legal Entity.ID]
    ,[Broker Legal Entity].MUID AS [Broker Legal Entity.MUID]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity.Name]
    ,[AW Legal Entity].Code AS [AW Legal Entity]
    , T.[uda_95_1791] AS [AW Legal Entity.ID]
    ,[AW Legal Entity].MUID AS [AW Legal Entity.MUID]
    ,[AW Legal Entity].Name AS [AW Legal Entity.Name]
    ,[TOBA Type].Code AS [TOBA Type]
    , T.[uda_95_1792] AS [TOBA Type.ID]
    ,[TOBA Type].MUID AS [TOBA Type.MUID]
    ,[TOBA Type].Name AS [TOBA Type.Name]
    ,T.[uda_95_1793] AS [TOBA Start Date]
    ,T.[uda_95_1794] AS [TOBA End Date]
    ,T.[uda_95_1795] AS [Premium Limit]
    ,T.[uda_95_1796] AS [Comments]
FROM mdm.[tbl_2_95_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_93_EN] AS [Broker Legal Entity]
    ON [Broker Legal Entity].ID = T.[uda_95_1790] AND [Broker Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_94_EN] AS [AW Legal Entity]
    ON [AW Legal Entity].ID = T.[uda_95_1791] AND [AW Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_96_EN] AS [TOBA Type]
    ON [TOBA Type].ID = T.[uda_95_1792] AND [TOBA Type].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
