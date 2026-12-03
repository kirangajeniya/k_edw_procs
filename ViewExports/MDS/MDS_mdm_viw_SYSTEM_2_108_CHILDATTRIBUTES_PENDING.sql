
CREATE VIEW mdm.[viw_SYSTEM_2_108_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_108_2025], NCHAR(0) /* @SysNull_Text */) AS [Line Of Business]
            ,CASE WHEN T.[uda_108_2025] IS NULL THEN 0 ELSE 1 END AS [Line Of Business.IsChanged]
            ,NULLIF(T.[uda_108_2026], -98765432101234567890/* @SysNull_Number */) AS [Year Of Account]
            ,CASE WHEN T.[uda_108_2026] IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
    ,[Class Of Business].Code AS [Class Of Business]
    , T.[uda_108_2027] AS [Class Of Business.ID]
    ,[Class Of Business].MUID AS [Class Of Business.MUID]
    ,[Class Of Business].Name AS [Class Of Business.Name]
    ,CASE WHEN T.[uda_108_2027]IS NULL THEN 0 ELSE 1 END AS [Class Of Business.IsChanged]
FROM mdm.[tbl_2_108_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_108_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class Of Business]
    ON [Class Of Business].ID = T.[uda_108_2027] AND [Class Of Business].Version_ID = T.Version_ID
