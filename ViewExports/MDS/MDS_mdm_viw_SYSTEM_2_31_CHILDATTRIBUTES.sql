
CREATE VIEW mdm.[viw_SYSTEM_2_31_CHILDATTRIBUTES]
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
    ,[Broker Group].Code AS [Broker Group]
    , T.[uda_31_636] AS [Broker Group.ID]
    ,[Broker Group].MUID AS [Broker Group.MUID]
    ,[Broker Group].Name AS [Broker Group.Name]
    ,[Region].Code AS [Region]
    , T.[uda_31_637] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
    ,[Broker Type].Code AS [Broker Type]
    , T.[uda_31_638] AS [Broker Type.ID]
    ,[Broker Type].MUID AS [Broker Type.MUID]
    ,[Broker Type].Name AS [Broker Type.Name]
    ,T.[uda_31_992] AS [Lloyds 8000 Code]
    ,[Broker Legal Entity].Code AS [Broker Legal Entity]
    , T.[uda_31_1788] AS [Broker Legal Entity.ID]
    ,[Broker Legal Entity].MUID AS [Broker Legal Entity.MUID]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity.Name]
    ,T.[uda_31_2100] AS [Address Street]
    ,T.[uda_31_2101] AS [Address Suburb]
    ,T.[uda_31_2102] AS [Address State]
    ,T.[uda_31_2103] AS [Address Postal Code]
    ,[Country].Code AS [Country]
    , T.[uda_31_2104] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,T.[uda_31_2105] AS [Account Name]
    ,[Account Type].Code AS [Account Type]
    , T.[uda_31_2106] AS [Account Type.ID]
    ,[Account Type].MUID AS [Account Type.MUID]
    ,[Account Type].Name AS [Account Type.Name]
    ,[Fairfax Parent Group].Code AS [Fairfax Parent Group]
    , T.[uda_31_2425] AS [Fairfax Parent Group.ID]
    ,[Fairfax Parent Group].MUID AS [Fairfax Parent Group.MUID]
    ,[Fairfax Parent Group].Name AS [Fairfax Parent Group.Name]
FROM mdm.[tbl_2_31_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_32_EN] AS [Broker Group]
    ON [Broker Group].ID = T.[uda_31_636] AND [Broker Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_35_EN] AS [Region]
    ON [Region].ID = T.[uda_31_637] AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_33_EN] AS [Broker Type]
    ON [Broker Type].ID = T.[uda_31_638] AND [Broker Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_93_EN] AS [Broker Legal Entity]
    ON [Broker Legal Entity].ID = T.[uda_31_1788] AND [Broker Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_60_EN] AS [Country]
    ON [Country].ID = T.[uda_31_2104] AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_109_EN] AS [Account Type]
    ON [Account Type].ID = T.[uda_31_2106] AND [Account Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_125_EN] AS [Fairfax Parent Group]
    ON [Fairfax Parent Group].ID = T.[uda_31_2425] AND [Fairfax Parent Group].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
