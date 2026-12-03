
CREATE VIEW mdm.[viw_SYSTEM_2_44_CHILDATTRIBUTES_PENDING]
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
    ,[Claim Team Manager].Code AS [Claim Team Manager]
    , T.[uda_44_2980] AS [Claim Team Manager.ID]
    ,[Claim Team Manager].MUID AS [Claim Team Manager.MUID]
    ,[Claim Team Manager].Name AS [Claim Team Manager.Name]
    ,CASE WHEN T.[uda_44_2980]IS NULL THEN 0 ELSE 1 END AS [Claim Team Manager.IsChanged]
FROM mdm.[tbl_2_44_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_44_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_43_EN] AS [Claim Team Manager]
    ON [Claim Team Manager].ID = T.[uda_44_2980] AND [Claim Team Manager].Version_ID = T.Version_ID
