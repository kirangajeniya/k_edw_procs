
CREATE VIEW mdm.[viw_SYSTEM_2_65_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_65_1187], NCHAR(0) /* @SysNull_Text */) AS [Forename]
            ,CASE WHEN T.[uda_65_1187] IS NULL THEN 0 ELSE 1 END AS [Forename.IsChanged]
    ,[Office].Code AS [Office]
    , T.[uda_65_1188] AS [Office.ID]
    ,[Office].MUID AS [Office.MUID]
    ,[Office].Name AS [Office.Name]
    ,CASE WHEN T.[uda_65_1188]IS NULL THEN 0 ELSE 1 END AS [Office.IsChanged]
            ,NULLIF(T.[uda_65_1189], NCHAR(0) /* @SysNull_Text */) AS [Surname]
            ,CASE WHEN T.[uda_65_1189] IS NULL THEN 0 ELSE 1 END AS [Surname.IsChanged]
            ,NULLIF(T.[uda_65_1542], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Date of Departure]
            ,CASE WHEN T.[uda_65_1542] IS NULL THEN 0 ELSE 1 END AS [Date of Departure.IsChanged]
FROM mdm.[tbl_2_65_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_65_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_64_EN] AS [Office]
    ON [Office].ID = T.[uda_65_1188] AND [Office].Version_ID = T.Version_ID
