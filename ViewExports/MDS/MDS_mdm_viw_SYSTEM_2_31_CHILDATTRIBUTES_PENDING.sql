
CREATE VIEW mdm.[viw_SYSTEM_2_31_CHILDATTRIBUTES_PENDING]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.CS_ID
    ,T.ID AS PD_ID
    ,T.Status_ID
    ,T.EN_ID AS ID
    ,T.MUID
    ,T.Version_ID
    ,NULLIF(T.Code, NCHAR(0) /* @SysNull_Text */) AS [Code]
    ,CASE WHEN T.Code IS NULL THEN 0 ELSE 1 END AS [Code.IsChanged]
    ,NULLIF(T.Name, NCHAR(0) /* @SysNull_Text */) AS [Name]
    ,CASE WHEN T.Name IS NULL THEN 0 ELSE 1 END AS [Name.IsChanged]
    ,T.Revision_ID AS LastChgTS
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
    ,CASE WHEN T.[uda_31_636]IS NULL THEN 0 ELSE 1 END AS [Broker Group.IsChanged]
    ,[Region].Code AS [Region]
    , T.[uda_31_637] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
    ,CASE WHEN T.[uda_31_637]IS NULL THEN 0 ELSE 1 END AS [Region.IsChanged]
    ,[Broker Type].Code AS [Broker Type]
    , T.[uda_31_638] AS [Broker Type.ID]
    ,[Broker Type].MUID AS [Broker Type.MUID]
    ,[Broker Type].Name AS [Broker Type.Name]
    ,CASE WHEN T.[uda_31_638]IS NULL THEN 0 ELSE 1 END AS [Broker Type.IsChanged]
            ,NULLIF(T.[uda_31_992], -98765432101234567890/* @SysNull_Number */) AS [Lloyds 8000 Code]
            ,CASE WHEN T.[uda_31_992] IS NULL THEN 0 ELSE 1 END AS [Lloyds 8000 Code.IsChanged]
    ,[Broker Legal Entity].Code AS [Broker Legal Entity]
    , T.[uda_31_1788] AS [Broker Legal Entity.ID]
    ,[Broker Legal Entity].MUID AS [Broker Legal Entity.MUID]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity.Name]
    ,CASE WHEN T.[uda_31_1788]IS NULL THEN 0 ELSE 1 END AS [Broker Legal Entity.IsChanged]
            ,NULLIF(T.[uda_31_2100], NCHAR(0) /* @SysNull_Text */) AS [Address Street]
            ,CASE WHEN T.[uda_31_2100] IS NULL THEN 0 ELSE 1 END AS [Address Street.IsChanged]
            ,NULLIF(T.[uda_31_2101], NCHAR(0) /* @SysNull_Text */) AS [Address Suburb]
            ,CASE WHEN T.[uda_31_2101] IS NULL THEN 0 ELSE 1 END AS [Address Suburb.IsChanged]
            ,NULLIF(T.[uda_31_2102], NCHAR(0) /* @SysNull_Text */) AS [Address State]
            ,CASE WHEN T.[uda_31_2102] IS NULL THEN 0 ELSE 1 END AS [Address State.IsChanged]
            ,NULLIF(T.[uda_31_2103], NCHAR(0) /* @SysNull_Text */) AS [Address Postal Code]
            ,CASE WHEN T.[uda_31_2103] IS NULL THEN 0 ELSE 1 END AS [Address Postal Code.IsChanged]
    ,[Country].Code AS [Country]
    , T.[uda_31_2104] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,CASE WHEN T.[uda_31_2104]IS NULL THEN 0 ELSE 1 END AS [Country.IsChanged]
            ,NULLIF(T.[uda_31_2105], NCHAR(0) /* @SysNull_Text */) AS [Account Name]
            ,CASE WHEN T.[uda_31_2105] IS NULL THEN 0 ELSE 1 END AS [Account Name.IsChanged]
    ,[Account Type].Code AS [Account Type]
    , T.[uda_31_2106] AS [Account Type.ID]
    ,[Account Type].MUID AS [Account Type.MUID]
    ,[Account Type].Name AS [Account Type.Name]
    ,CASE WHEN T.[uda_31_2106]IS NULL THEN 0 ELSE 1 END AS [Account Type.IsChanged]
    ,[Fairfax Parent Group].Code AS [Fairfax Parent Group]
    , T.[uda_31_2425] AS [Fairfax Parent Group.ID]
    ,[Fairfax Parent Group].MUID AS [Fairfax Parent Group.MUID]
    ,[Fairfax Parent Group].Name AS [Fairfax Parent Group.Name]
    ,CASE WHEN T.[uda_31_2425]IS NULL THEN 0 ELSE 1 END AS [Fairfax Parent Group.IsChanged]
FROM mdm.[tbl_2_31_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_31_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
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
