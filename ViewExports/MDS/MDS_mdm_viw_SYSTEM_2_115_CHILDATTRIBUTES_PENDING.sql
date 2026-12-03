
CREATE VIEW mdm.[viw_SYSTEM_2_115_CHILDATTRIBUTES_PENDING]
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
    ,[Country].Code AS [Country]
    , T.[uda_115_2231] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,CASE WHEN T.[uda_115_2231]IS NULL THEN 0 ELSE 1 END AS [Country.IsChanged]
    ,[Part 7 Transferring Status].Code AS [Part 7 Transferring Status]
    , T.[uda_115_2232] AS [Part 7 Transferring Status.ID]
    ,[Part 7 Transferring Status].MUID AS [Part 7 Transferring Status.MUID]
    ,[Part 7 Transferring Status].Name AS [Part 7 Transferring Status.Name]
    ,CASE WHEN T.[uda_115_2232]IS NULL THEN 0 ELSE 1 END AS [Part 7 Transferring Status.IsChanged]
    ,[Regulated Excluded Code].Code AS [Regulated Excluded Code]
    , T.[uda_115_2234] AS [Regulated Excluded Code.ID]
    ,[Regulated Excluded Code].MUID AS [Regulated Excluded Code.MUID]
    ,[Regulated Excluded Code].Name AS [Regulated Excluded Code.Name]
    ,CASE WHEN T.[uda_115_2234]IS NULL THEN 0 ELSE 1 END AS [Regulated Excluded Code.IsChanged]
FROM mdm.[tbl_2_115_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_115_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_60_EN] AS [Country]
    ON [Country].ID = T.[uda_115_2231] AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_116_EN] AS [Part 7 Transferring Status]
    ON [Part 7 Transferring Status].ID = T.[uda_115_2232] AND [Part 7 Transferring Status].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Regulated Excluded Code]
    ON [Regulated Excluded Code].ID = T.[uda_115_2234] AND [Regulated Excluded Code].Version_ID = T.Version_ID
