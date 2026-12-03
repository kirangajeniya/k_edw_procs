
CREATE VIEW mdm.[viw_SYSTEM_5_160_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_160_3219], -98765432101234567890/* @SysNull_Number */) AS [TerritoryNum]
            ,CASE WHEN T.[uda_160_3219] IS NULL THEN 0 ELSE 1 END AS [TerritoryNum.IsChanged]
            ,NULLIF(T.[uda_160_3220], NCHAR(0) /* @SysNull_Text */) AS [State]
            ,CASE WHEN T.[uda_160_3220] IS NULL THEN 0 ELSE 1 END AS [State.IsChanged]
FROM mdm.[tbl_5_160_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_5_160_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
