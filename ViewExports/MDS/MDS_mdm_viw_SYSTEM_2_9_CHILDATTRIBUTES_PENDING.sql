
CREATE VIEW mdm.[viw_SYSTEM_2_9_CHILDATTRIBUTES_PENDING]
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
    ,[T9 Property Casualty Split].Code AS [T9 Property Casualty Split]
    , T.[uda_9_500] AS [T9 Property Casualty Split.ID]
    ,[T9 Property Casualty Split].MUID AS [T9 Property Casualty Split.MUID]
    ,[T9 Property Casualty Split].Name AS [T9 Property Casualty Split.Name]
    ,CASE WHEN T.[uda_9_500]IS NULL THEN 0 ELSE 1 END AS [T9 Property Casualty Split.IsChanged]
    ,[Tail].Code AS [Tail]
    , T.[uda_9_501] AS [Tail.ID]
    ,[Tail].MUID AS [Tail.MUID]
    ,[Tail].Name AS [Tail.Name]
    ,CASE WHEN T.[uda_9_501]IS NULL THEN 0 ELSE 1 END AS [Tail.IsChanged]
FROM mdm.[tbl_2_9_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_9_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [T9 Property Casualty Split]
    ON [T9 Property Casualty Split].ID = T.[uda_9_500] AND [T9 Property Casualty Split].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_26_EN] AS [Tail]
    ON [Tail].ID = T.[uda_9_501] AND [Tail].Version_ID = T.Version_ID
