
CREATE VIEW mdm.[viw_SYSTEM_2_95_CHILDATTRIBUTES_PENDING]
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
    ,[Broker Legal Entity].Code AS [Broker Legal Entity]
    , T.[uda_95_1790] AS [Broker Legal Entity.ID]
    ,[Broker Legal Entity].MUID AS [Broker Legal Entity.MUID]
    ,[Broker Legal Entity].Name AS [Broker Legal Entity.Name]
    ,CASE WHEN T.[uda_95_1790]IS NULL THEN 0 ELSE 1 END AS [Broker Legal Entity.IsChanged]
    ,[AW Legal Entity].Code AS [AW Legal Entity]
    , T.[uda_95_1791] AS [AW Legal Entity.ID]
    ,[AW Legal Entity].MUID AS [AW Legal Entity.MUID]
    ,[AW Legal Entity].Name AS [AW Legal Entity.Name]
    ,CASE WHEN T.[uda_95_1791]IS NULL THEN 0 ELSE 1 END AS [AW Legal Entity.IsChanged]
    ,[TOBA Type].Code AS [TOBA Type]
    , T.[uda_95_1792] AS [TOBA Type.ID]
    ,[TOBA Type].MUID AS [TOBA Type.MUID]
    ,[TOBA Type].Name AS [TOBA Type.Name]
    ,CASE WHEN T.[uda_95_1792]IS NULL THEN 0 ELSE 1 END AS [TOBA Type.IsChanged]
            ,NULLIF(T.[uda_95_1793], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [TOBA Start Date]
            ,CASE WHEN T.[uda_95_1793] IS NULL THEN 0 ELSE 1 END AS [TOBA Start Date.IsChanged]
            ,NULLIF(T.[uda_95_1794], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [TOBA End Date]
            ,CASE WHEN T.[uda_95_1794] IS NULL THEN 0 ELSE 1 END AS [TOBA End Date.IsChanged]
            ,NULLIF(T.[uda_95_1795], -98765432101234567890/* @SysNull_Number */) AS [Premium Limit]
            ,CASE WHEN T.[uda_95_1795] IS NULL THEN 0 ELSE 1 END AS [Premium Limit.IsChanged]
            ,NULLIF(T.[uda_95_1796], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_95_1796] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_2_95_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_95_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_93_EN] AS [Broker Legal Entity]
    ON [Broker Legal Entity].ID = T.[uda_95_1790] AND [Broker Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_94_EN] AS [AW Legal Entity]
    ON [AW Legal Entity].ID = T.[uda_95_1791] AND [AW Legal Entity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_96_EN] AS [TOBA Type]
    ON [TOBA Type].ID = T.[uda_95_1792] AND [TOBA Type].Version_ID = T.Version_ID
