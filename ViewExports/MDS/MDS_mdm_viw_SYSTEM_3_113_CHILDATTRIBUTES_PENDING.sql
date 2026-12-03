
CREATE VIEW mdm.[viw_SYSTEM_3_113_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_113_2172], NCHAR(0) /* @SysNull_Text */) AS [Region]
            ,CASE WHEN T.[uda_113_2172] IS NULL THEN 0 ELSE 1 END AS [Region.IsChanged]
            ,NULLIF(T.[uda_113_2173], -98765432101234567890/* @SysNull_Number */) AS [Year]
            ,CASE WHEN T.[uda_113_2173] IS NULL THEN 0 ELSE 1 END AS [Year.IsChanged]
            ,NULLIF(T.[uda_113_2174], -98765432101234567890/* @SysNull_Number */) AS [Quarter]
            ,CASE WHEN T.[uda_113_2174] IS NULL THEN 0 ELSE 1 END AS [Quarter.IsChanged]
            ,NULLIF(T.[uda_113_2175], NCHAR(0) /* @SysNull_Text */) AS [Product Line]
            ,CASE WHEN T.[uda_113_2175] IS NULL THEN 0 ELSE 1 END AS [Product Line.IsChanged]
            ,NULLIF(T.[uda_113_2176], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Form Date]
            ,CASE WHEN T.[uda_113_2176] IS NULL THEN 0 ELSE 1 END AS [Form Date.IsChanged]
            ,NULLIF(T.[uda_113_2177], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Product Release Date]
            ,CASE WHEN T.[uda_113_2177] IS NULL THEN 0 ELSE 1 END AS [Product Release Date.IsChanged]
            ,NULLIF(T.[uda_113_2178], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_113_2178] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_3_113_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_113_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
