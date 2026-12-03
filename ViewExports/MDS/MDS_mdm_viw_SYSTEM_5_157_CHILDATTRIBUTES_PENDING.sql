
CREATE VIEW mdm.[viw_SYSTEM_5_157_CHILDATTRIBUTES_PENDING]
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
    , T.[uda_157_3208] AS [StateFiling.ID]
    ,[StateFiling].MUID AS [StateFiling.MUID]
    ,[StateFiling].Name AS [StateFiling.Name]
    ,CASE WHEN T.[uda_157_3208]IS NULL THEN 0 ELSE 1 END AS [StateFiling.IsChanged]
    ,[Class].Code AS [Class]
    , T.[uda_157_3209] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
    ,CASE WHEN T.[uda_157_3209]IS NULL THEN 0 ELSE 1 END AS [Class.IsChanged]
            ,NULLIF(T.[uda_157_3210], NCHAR(0) /* @SysNull_Text */) AS [LossCost]
            ,CASE WHEN T.[uda_157_3210] IS NULL THEN 0 ELSE 1 END AS [LossCost.IsChanged]
FROM mdm.[tbl_5_157_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_5_157_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_5_159_EN] AS [StateFiling]
    ON [StateFiling].ID = T.[uda_157_3208] AND [StateFiling].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class]
    ON [Class].ID = T.[uda_157_3209] AND [Class].Version_ID = T.Version_ID
