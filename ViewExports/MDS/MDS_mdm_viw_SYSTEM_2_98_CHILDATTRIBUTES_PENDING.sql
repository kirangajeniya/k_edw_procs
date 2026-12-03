
CREATE VIEW mdm.[viw_SYSTEM_2_98_CHILDATTRIBUTES_PENDING]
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
    , T.[uda_98_1849] AS [FairFaxAbbrv.ID]
    ,[FairFaxAbbrv].MUID AS [FairFaxAbbrv.MUID]
    ,[FairFaxAbbrv].Name AS [FairFaxAbbrv.Name]
    ,CASE WHEN T.[uda_98_1849]IS NULL THEN 0 ELSE 1 END AS [FairFaxAbbrv.IsChanged]
    ,[Reviewed].Code AS [Reviewed]
    , T.[uda_98_2030] AS [Reviewed.ID]
    ,[Reviewed].MUID AS [Reviewed.MUID]
    ,[Reviewed].Name AS [Reviewed.Name]
    ,CASE WHEN T.[uda_98_2030]IS NULL THEN 0 ELSE 1 END AS [Reviewed.IsChanged]
    ,[FIRV Related].Code AS [FIRV Related]
    , T.[uda_98_2179] AS [FIRV Related.ID]
    ,[FIRV Related].MUID AS [FIRV Related.MUID]
    ,[FIRV Related].Name AS [FIRV Related.Name]
    ,CASE WHEN T.[uda_98_2179]IS NULL THEN 0 ELSE 1 END AS [FIRV Related.IsChanged]
FROM mdm.[tbl_2_98_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_98_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_99_EN] AS [FairFaxAbbrv]
    ON [FairFaxAbbrv].ID = T.[uda_98_1849] AND [FairFaxAbbrv].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Reviewed]
    ON [Reviewed].ID = T.[uda_98_2030] AND [Reviewed].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [FIRV Related]
    ON [FIRV Related].ID = T.[uda_98_2179] AND [FIRV Related].Version_ID = T.Version_ID
