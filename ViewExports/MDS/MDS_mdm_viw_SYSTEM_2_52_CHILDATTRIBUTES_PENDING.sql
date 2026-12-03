
CREATE VIEW mdm.[viw_SYSTEM_2_52_CHILDATTRIBUTES_PENDING]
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
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_52_1007] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,CASE WHEN T.[uda_52_1007]IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
    ,[Department].Code AS [Department]
    , T.[uda_52_1008] AS [Department.ID]
    ,[Department].MUID AS [Department.MUID]
    ,[Department].Name AS [Department.Name]
    ,CASE WHEN T.[uda_52_1008]IS NULL THEN 0 ELSE 1 END AS [Department.IsChanged]
    ,[Line of Business].Code AS [Line of Business]
    , T.[uda_52_1009] AS [Line of Business.ID]
    ,[Line of Business].MUID AS [Line of Business.MUID]
    ,[Line of Business].Name AS [Line of Business.Name]
    ,CASE WHEN T.[uda_52_1009]IS NULL THEN 0 ELSE 1 END AS [Line of Business.IsChanged]
    ,[Product].Code AS [Product]
    , T.[uda_52_1010] AS [Product.ID]
    ,[Product].MUID AS [Product.MUID]
    ,[Product].Name AS [Product.Name]
    ,CASE WHEN T.[uda_52_1010]IS NULL THEN 0 ELSE 1 END AS [Product.IsChanged]
    ,[Class of Business].Code AS [Class of Business]
    , T.[uda_52_1011] AS [Class of Business.ID]
    ,[Class of Business].MUID AS [Class of Business.MUID]
    ,[Class of Business].Name AS [Class of Business.Name]
    ,CASE WHEN T.[uda_52_1011]IS NULL THEN 0 ELSE 1 END AS [Class of Business.IsChanged]
    ,[T2 Line Of Business].Code AS [T2 Line Of Business]
    , T.[uda_52_1012] AS [T2 Line Of Business.ID]
    ,[T2 Line Of Business].MUID AS [T2 Line Of Business.MUID]
    ,[T2 Line Of Business].Name AS [T2 Line Of Business.Name]
    ,CASE WHEN T.[uda_52_1012]IS NULL THEN 0 ELSE 1 END AS [T2 Line Of Business.IsChanged]
    ,[T9 Property Casualty Split].Code AS [T9 Property Casualty Split]
    , T.[uda_52_1013] AS [T9 Property Casualty Split.ID]
    ,[T9 Property Casualty Split].MUID AS [T9 Property Casualty Split.MUID]
    ,[T9 Property Casualty Split].Name AS [T9 Property Casualty Split.Name]
    ,CASE WHEN T.[uda_52_1013]IS NULL THEN 0 ELSE 1 END AS [T9 Property Casualty Split.IsChanged]
FROM mdm.[tbl_2_52_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_52_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_52_1007] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department]
    ON [Department].ID = T.[uda_52_1008] AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business]
    ON [Line of Business].ID = T.[uda_52_1009] AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_56_EN] AS [Product]
    ON [Product].ID = T.[uda_52_1010] AND [Product].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class of Business]
    ON [Class of Business].ID = T.[uda_52_1011] AND [Class of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_24_EN] AS [T2 Line Of Business]
    ON [T2 Line Of Business].ID = T.[uda_52_1012] AND [T2 Line Of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [T9 Property Casualty Split]
    ON [T9 Property Casualty Split].ID = T.[uda_52_1013] AND [T9 Property Casualty Split].Version_ID = T.Version_ID
