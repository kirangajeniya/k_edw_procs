
CREATE VIEW mdm.[viw_SYSTEM_2_128_CHILDATTRIBUTES]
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
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_128_2494] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,T.[uda_128_2496] AS [L01]
    ,T.[uda_128_2495] AS [Non ULAE Provision]
    ,T.[uda_128_2497] AS [Non ULAE Provision Claim Split]
    ,T.[uda_128_2498] AS [Non ULAE Provision Premium Split]
FROM mdm.[tbl_2_128_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_128_2494] AND [Jurisdiction].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
