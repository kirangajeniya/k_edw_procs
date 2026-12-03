
CREATE VIEW mdm.[viw_SYSTEM_2_91_CHILDATTRIBUTES_PENDING]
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
    ,[FairFaxAbbrv].Code AS [FairFaxAbbrv]
    , T.[uda_91_1850] AS [FairFaxAbbrv.ID]
    ,[FairFaxAbbrv].MUID AS [FairFaxAbbrv.MUID]
    ,[FairFaxAbbrv].Name AS [FairFaxAbbrv.Name]
    ,CASE WHEN T.[uda_91_1850]IS NULL THEN 0 ELSE 1 END AS [FairFaxAbbrv.IsChanged]
FROM mdm.[tbl_2_91_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_91_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_99_EN] AS [FairFaxAbbrv]
    ON [FairFaxAbbrv].ID = T.[uda_91_1850] AND [FairFaxAbbrv].Version_ID = T.Version_ID
