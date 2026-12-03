
CREATE VIEW mdm.[viw_SYSTEM_2_24_CHILDATTRIBUTES_PENDING]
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
    ,[Default T9].Code AS [Default T9]
    , T.[uda_24_522] AS [Default T9.ID]
    ,[Default T9].MUID AS [Default T9.MUID]
    ,[Default T9].Name AS [Default T9.Name]
    ,CASE WHEN T.[uda_24_522]IS NULL THEN 0 ELSE 1 END AS [Default T9.IsChanged]
            ,NULLIF(T.[uda_24_523], NCHAR(0) /* @SysNull_Text */) AS [50pc ULAE Cede]
            ,CASE WHEN T.[uda_24_523] IS NULL THEN 0 ELSE 1 END AS [50pc ULAE Cede.IsChanged]
FROM mdm.[tbl_2_24_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_24_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [Default T9]
    ON [Default T9].ID = T.[uda_24_522] AND [Default T9].Version_ID = T.Version_ID
