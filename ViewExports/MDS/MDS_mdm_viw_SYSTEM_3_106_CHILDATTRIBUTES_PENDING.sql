
CREATE VIEW mdm.[viw_SYSTEM_3_106_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_106_1995], NCHAR(0) /* @SysNull_Text */) AS [QueryItem]
            ,CASE WHEN T.[uda_106_1995] IS NULL THEN 0 ELSE 1 END AS [QueryItem.IsChanged]
            ,NULLIF(T.[uda_106_1996], NCHAR(0) /* @SysNull_Text */) AS [Also Known As]
            ,CASE WHEN T.[uda_106_1996] IS NULL THEN 0 ELSE 1 END AS [Also Known As.IsChanged]
            ,NULLIF(T.[uda_106_1997], NCHAR(0) /* @SysNull_Text */) AS [Additional Comments]
            ,CASE WHEN T.[uda_106_1997] IS NULL THEN 0 ELSE 1 END AS [Additional Comments.IsChanged]
            ,NULLIF(T.[uda_106_1998], NCHAR(0) /* @SysNull_Text */) AS [Sample Data]
            ,CASE WHEN T.[uda_106_1998] IS NULL THEN 0 ELSE 1 END AS [Sample Data.IsChanged]
FROM mdm.[tbl_3_106_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_106_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
