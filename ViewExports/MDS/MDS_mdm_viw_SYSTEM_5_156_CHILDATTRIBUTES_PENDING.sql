
CREATE VIEW mdm.[viw_SYSTEM_5_156_CHILDATTRIBUTES_PENDING]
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
    ,[StateFiling].Code AS [StateFiling]
    , T.[uda_156_3204] AS [StateFiling.ID]
    ,[StateFiling].MUID AS [StateFiling.MUID]
    ,[StateFiling].Name AS [StateFiling.Name]
    ,CASE WHEN T.[uda_156_3204]IS NULL THEN 0 ELSE 1 END AS [StateFiling.IsChanged]
    ,[Class].Code AS [Class]
    , T.[uda_156_3205] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
    ,CASE WHEN T.[uda_156_3205]IS NULL THEN 0 ELSE 1 END AS [Class.IsChanged]
    ,[Territory].Code AS [Territory]
    , T.[uda_156_3206] AS [Territory.ID]
    ,[Territory].MUID AS [Territory.MUID]
    ,[Territory].Name AS [Territory.Name]
    ,CASE WHEN T.[uda_156_3206]IS NULL THEN 0 ELSE 1 END AS [Territory.IsChanged]
            ,NULLIF(T.[uda_156_3207], NCHAR(0) /* @SysNull_Text */) AS [LossCost]
            ,CASE WHEN T.[uda_156_3207] IS NULL THEN 0 ELSE 1 END AS [LossCost.IsChanged]
FROM mdm.[tbl_5_156_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_5_156_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_5_159_EN] AS [StateFiling]
    ON [StateFiling].ID = T.[uda_156_3204] AND [StateFiling].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class]
    ON [Class].ID = T.[uda_156_3205] AND [Class].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_160_EN] AS [Territory]
    ON [Territory].ID = T.[uda_156_3206] AND [Territory].Version_ID = T.Version_ID
