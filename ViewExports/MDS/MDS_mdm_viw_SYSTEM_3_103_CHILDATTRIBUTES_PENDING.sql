
CREATE VIEW mdm.[viw_SYSTEM_3_103_CHILDATTRIBUTES_PENDING]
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
    ,[Schedule].Code AS [Schedule]
    , T.[uda_103_1957] AS [Schedule.ID]
    ,[Schedule].MUID AS [Schedule.MUID]
    ,[Schedule].Name AS [Schedule.Name]
    ,CASE WHEN T.[uda_103_1957]IS NULL THEN 0 ELSE 1 END AS [Schedule.IsChanged]
            ,NULLIF(T.[uda_103_1958], NCHAR(0) /* @SysNull_Text */) AS [Policy Number]
            ,CASE WHEN T.[uda_103_1958] IS NULL THEN 0 ELSE 1 END AS [Policy Number.IsChanged]
            ,NULLIF(T.[uda_103_1959], NCHAR(0) /* @SysNull_Text */) AS [Recipient List]
            ,CASE WHEN T.[uda_103_1959] IS NULL THEN 0 ELSE 1 END AS [Recipient List.IsChanged]
            ,NULLIF(T.[uda_103_1960], NCHAR(0) /* @SysNull_Text */) AS [CC List]
            ,CASE WHEN T.[uda_103_1960] IS NULL THEN 0 ELSE 1 END AS [CC List.IsChanged]
    ,[Type].Code AS [Type]
    , T.[uda_103_1961] AS [Type.ID]
    ,[Type].MUID AS [Type.MUID]
    ,[Type].Name AS [Type.Name]
    ,CASE WHEN T.[uda_103_1961]IS NULL THEN 0 ELSE 1 END AS [Type.IsChanged]
            ,NULLIF(T.[uda_103_1962], NCHAR(0) /* @SysNull_Text */) AS [Notes]
            ,CASE WHEN T.[uda_103_1962] IS NULL THEN 0 ELSE 1 END AS [Notes.IsChanged]
FROM mdm.[tbl_3_103_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_103_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_3_104_EN] AS [Schedule]
    ON [Schedule].ID = T.[uda_103_1957] AND [Schedule].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_3_105_EN] AS [Type]
    ON [Type].ID = T.[uda_103_1961] AND [Type].Version_ID = T.Version_ID
