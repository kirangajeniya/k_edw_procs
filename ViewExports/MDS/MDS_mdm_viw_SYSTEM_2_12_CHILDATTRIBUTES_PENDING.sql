
CREATE VIEW mdm.[viw_SYSTEM_2_12_CHILDATTRIBUTES_PENDING]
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
    ,[Material Currency].Code AS [Material Currency]
    , T.[uda_12_504] AS [Material Currency.ID]
    ,[Material Currency].MUID AS [Material Currency.MUID]
    ,[Material Currency].Name AS [Material Currency.Name]
    ,CASE WHEN T.[uda_12_504]IS NULL THEN 0 ELSE 1 END AS [Material Currency.IsChanged]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality]
    , T.[uda_12_1437] AS [EIOPA Materiality.ID]
    ,[EIOPA Materiality].MUID AS [EIOPA Materiality.MUID]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality.Name]
    ,CASE WHEN T.[uda_12_1437]IS NULL THEN 0 ELSE 1 END AS [EIOPA Materiality.IsChanged]
FROM mdm.[tbl_2_12_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_12_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Material Currency]
    ON [Material Currency].ID = T.[uda_12_504] AND [Material Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality]
    ON [EIOPA Materiality].ID = T.[uda_12_1437] AND [EIOPA Materiality].Version_ID = T.Version_ID
