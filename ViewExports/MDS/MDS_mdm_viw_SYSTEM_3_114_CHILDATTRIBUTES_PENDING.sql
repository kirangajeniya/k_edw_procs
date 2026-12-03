
CREATE VIEW mdm.[viw_SYSTEM_3_114_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_114_2196], NCHAR(0) /* @SysNull_Text */) AS [Broker Group Code]
            ,CASE WHEN T.[uda_114_2196] IS NULL THEN 0 ELSE 1 END AS [Broker Group Code.IsChanged]
            ,NULLIF(T.[uda_114_2197], NCHAR(0) /* @SysNull_Text */) AS [ContactEmail]
            ,CASE WHEN T.[uda_114_2197] IS NULL THEN 0 ELSE 1 END AS [ContactEmail.IsChanged]
            ,NULLIF(T.[uda_114_2198], NCHAR(0) /* @SysNull_Text */) AS [Email_Type]
            ,CASE WHEN T.[uda_114_2198] IS NULL THEN 0 ELSE 1 END AS [Email_Type.IsChanged]
FROM mdm.[tbl_3_114_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_114_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
