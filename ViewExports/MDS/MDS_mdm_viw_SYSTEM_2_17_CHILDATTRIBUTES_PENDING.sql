
CREATE VIEW mdm.[viw_SYSTEM_2_17_CHILDATTRIBUTES_PENDING]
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
    ,[Participant].Code AS [Participant]
    , T.[uda_17_510] AS [Participant.ID]
    ,[Participant].MUID AS [Participant.MUID]
    ,[Participant].Name AS [Participant.Name]
    ,CASE WHEN T.[uda_17_510]IS NULL THEN 0 ELSE 1 END AS [Participant.IsChanged]
    ,[Credit Rating Sub Rating].Code AS [Credit Rating Sub Rating]
    , T.[uda_17_511] AS [Credit Rating Sub Rating.ID]
    ,[Credit Rating Sub Rating].MUID AS [Credit Rating Sub Rating.MUID]
    ,[Credit Rating Sub Rating].Name AS [Credit Rating Sub Rating.Name]
    ,CASE WHEN T.[uda_17_511]IS NULL THEN 0 ELSE 1 END AS [Credit Rating Sub Rating.IsChanged]
FROM mdm.[tbl_2_17_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_17_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_16_EN] AS [Participant]
    ON [Participant].ID = T.[uda_17_510] AND [Participant].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [Credit Rating Sub Rating]
    ON [Credit Rating Sub Rating].ID = T.[uda_17_511] AND [Credit Rating Sub Rating].Version_ID = T.Version_ID
