
CREATE VIEW mdm.[viw_SYSTEM_2_37_CHILDATTRIBUTES_PENDING]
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
    ,[US State].Code AS [US State]
    , T.[uda_37_657] AS [US State.ID]
    ,[US State].MUID AS [US State.MUID]
    ,[US State].Name AS [US State.Name]
    ,CASE WHEN T.[uda_37_657]IS NULL THEN 0 ELSE 1 END AS [US State.IsChanged]
    ,[Business Development Area].Code AS [Business Development Area]
    , T.[uda_37_658] AS [Business Development Area.ID]
    ,[Business Development Area].MUID AS [Business Development Area.MUID]
    ,[Business Development Area].Name AS [Business Development Area.Name]
    ,CASE WHEN T.[uda_37_658]IS NULL THEN 0 ELSE 1 END AS [Business Development Area.IsChanged]
FROM mdm.[tbl_2_37_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_37_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_36_EN] AS [US State]
    ON [US State].ID = T.[uda_37_657] AND [US State].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_34_EN] AS [Business Development Area]
    ON [Business Development Area].ID = T.[uda_37_658] AND [Business Development Area].Version_ID = T.Version_ID
