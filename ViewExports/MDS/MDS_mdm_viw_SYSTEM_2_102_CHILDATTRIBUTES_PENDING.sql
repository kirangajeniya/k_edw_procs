
CREATE VIEW mdm.[viw_SYSTEM_2_102_CHILDATTRIBUTES_PENDING]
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
    ,[Master Policy].Code AS [Master Policy]
    , T.[uda_102_1906] AS [Master Policy.ID]
    ,[Master Policy].MUID AS [Master Policy.MUID]
    ,[Master Policy].Name AS [Master Policy.Name]
    ,CASE WHEN T.[uda_102_1906]IS NULL THEN 0 ELSE 1 END AS [Master Policy.IsChanged]
    ,[Branch].Code AS [Branch]
    , T.[uda_102_1907] AS [Branch.ID]
    ,[Branch].MUID AS [Branch.MUID]
    ,[Branch].Name AS [Branch.Name]
    ,CASE WHEN T.[uda_102_1907]IS NULL THEN 0 ELSE 1 END AS [Branch.IsChanged]
            ,NULLIF(T.[uda_102_1908], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_102_1908] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_2_102_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_102_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_68_EN] AS [Master Policy]
    ON [Master Policy].ID = T.[uda_102_1906] AND [Master Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_45_EN] AS [Branch]
    ON [Branch].ID = T.[uda_102_1907] AND [Branch].Version_ID = T.Version_ID
