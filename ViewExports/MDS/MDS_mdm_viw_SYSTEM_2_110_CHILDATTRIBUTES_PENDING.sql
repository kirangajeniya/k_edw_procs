
CREATE VIEW mdm.[viw_SYSTEM_2_110_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_110_2107], NCHAR(0) /* @SysNull_Text */) AS [Email Type]
            ,CASE WHEN T.[uda_110_2107] IS NULL THEN 0 ELSE 1 END AS [Email Type.IsChanged]
            ,NULLIF(T.[uda_110_2108], NCHAR(0) /* @SysNull_Text */) AS [Broker Phone]
            ,CASE WHEN T.[uda_110_2108] IS NULL THEN 0 ELSE 1 END AS [Broker Phone.IsChanged]
    ,[Broker Code].Code AS [Broker Code]
    , T.[uda_110_2109] AS [Broker Code.ID]
    ,[Broker Code].MUID AS [Broker Code.MUID]
    ,[Broker Code].Name AS [Broker Code.Name]
    ,CASE WHEN T.[uda_110_2109]IS NULL THEN 0 ELSE 1 END AS [Broker Code.IsChanged]
FROM mdm.[tbl_2_110_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_110_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_31_EN] AS [Broker Code]
    ON [Broker Code].ID = T.[uda_110_2109] AND [Broker Code].Version_ID = T.Version_ID
