
CREATE VIEW mdm.[viw_SYSTEM_2_66_CHILDATTRIBUTES_PENDING]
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
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_66_1206] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,CASE WHEN T.[uda_66_1206]IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_66_1207] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,CASE WHEN T.[uda_66_1207]IS NULL THEN 0 ELSE 1 END AS [Lloyds Risk Code.IsChanged]
    ,[Permitted Flag].Code AS [Permitted Flag]
    , T.[uda_66_1208] AS [Permitted Flag.ID]
    ,[Permitted Flag].MUID AS [Permitted Flag.MUID]
    ,[Permitted Flag].Name AS [Permitted Flag.Name]
    ,CASE WHEN T.[uda_66_1208]IS NULL THEN 0 ELSE 1 END AS [Permitted Flag.IsChanged]
FROM mdm.[tbl_2_66_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_66_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_66_1206] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_66_1207] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Permitted Flag]
    ON [Permitted Flag].ID = T.[uda_66_1208] AND [Permitted Flag].Version_ID = T.Version_ID
