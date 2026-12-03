
CREATE VIEW mdm.[viw_SYSTEM_2_140_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_140_2826], NCHAR(0) /* @SysNull_Text */) AS [Assured Code]
            ,CASE WHEN T.[uda_140_2826] IS NULL THEN 0 ELSE 1 END AS [Assured Code.IsChanged]
            ,NULLIF(T.[uda_140_2827], NCHAR(0) /* @SysNull_Text */) AS [Assured Legal Name]
            ,CASE WHEN T.[uda_140_2827] IS NULL THEN 0 ELSE 1 END AS [Assured Legal Name.IsChanged]
    ,[Assured Client].Code AS [Assured Client]
    , T.[uda_140_2828] AS [Assured Client.ID]
    ,[Assured Client].MUID AS [Assured Client.MUID]
    ,[Assured Client].Name AS [Assured Client.Name]
    ,CASE WHEN T.[uda_140_2828]IS NULL THEN 0 ELSE 1 END AS [Assured Client.IsChanged]
    ,[Domestic Parent].Code AS [Domestic Parent]
    , T.[uda_140_2829] AS [Domestic Parent.ID]
    ,[Domestic Parent].MUID AS [Domestic Parent.MUID]
    ,[Domestic Parent].Name AS [Domestic Parent.Name]
    ,CASE WHEN T.[uda_140_2829]IS NULL THEN 0 ELSE 1 END AS [Domestic Parent.IsChanged]
    ,[Global Parent].Code AS [Global Parent]
    , T.[uda_140_2830] AS [Global Parent.ID]
    ,[Global Parent].MUID AS [Global Parent.MUID]
    ,[Global Parent].Name AS [Global Parent.Name]
    ,CASE WHEN T.[uda_140_2830]IS NULL THEN 0 ELSE 1 END AS [Global Parent.IsChanged]
    ,[Project Policy].Code AS [Project Policy]
    , T.[uda_140_2831] AS [Project Policy.ID]
    ,[Project Policy].MUID AS [Project Policy.MUID]
    ,[Project Policy].Name AS [Project Policy.Name]
    ,CASE WHEN T.[uda_140_2831]IS NULL THEN 0 ELSE 1 END AS [Project Policy.IsChanged]
    ,[Project Related Party].Code AS [Project Related Party]
    , T.[uda_140_2832] AS [Project Related Party.ID]
    ,[Project Related Party].MUID AS [Project Related Party.MUID]
    ,[Project Related Party].Name AS [Project Related Party.Name]
    ,CASE WHEN T.[uda_140_2832]IS NULL THEN 0 ELSE 1 END AS [Project Related Party.IsChanged]
            ,NULLIF(T.[uda_140_2833], NCHAR(0) /* @SysNull_Text */) AS [Client Group Reporting Name]
            ,CASE WHEN T.[uda_140_2833] IS NULL THEN 0 ELSE 1 END AS [Client Group Reporting Name.IsChanged]
            ,NULLIF(T.[uda_140_2834], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Start Date]
            ,CASE WHEN T.[uda_140_2834] IS NULL THEN 0 ELSE 1 END AS [Start Date.IsChanged]
            ,NULLIF(T.[uda_140_2835], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [End Date]
            ,CASE WHEN T.[uda_140_2835] IS NULL THEN 0 ELSE 1 END AS [End Date.IsChanged]
            ,NULLIF(T.[uda_140_2836], NCHAR(0) /* @SysNull_Text */) AS [Change Description]
            ,CASE WHEN T.[uda_140_2836] IS NULL THEN 0 ELSE 1 END AS [Change Description.IsChanged]
FROM mdm.[tbl_2_140_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_140_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Assured Client]
    ON [Assured Client].ID = T.[uda_140_2828] AND [Assured Client].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Domestic Parent]
    ON [Domestic Parent].ID = T.[uda_140_2829] AND [Domestic Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Global Parent]
    ON [Global Parent].ID = T.[uda_140_2830] AND [Global Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Project Policy]
    ON [Project Policy].ID = T.[uda_140_2831] AND [Project Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Project Related Party]
    ON [Project Related Party].ID = T.[uda_140_2832] AND [Project Related Party].Version_ID = T.Version_ID
