
CREATE VIEW mdm.[viw_SYSTEM_2_146_CHILDATTRIBUTES_PENDING]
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
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_146_2972] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,CASE WHEN T.[uda_146_2972]IS NULL THEN 0 ELSE 1 END AS [Lloyds Risk Code.IsChanged]
    ,[Actuarial LOB].Code AS [Actuarial LOB]
    , T.[uda_146_2973] AS [Actuarial LOB.ID]
    ,[Actuarial LOB].MUID AS [Actuarial LOB.MUID]
    ,[Actuarial LOB].Name AS [Actuarial LOB.Name]
    ,CASE WHEN T.[uda_146_2973]IS NULL THEN 0 ELSE 1 END AS [Actuarial LOB.IsChanged]
FROM mdm.[tbl_2_146_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_146_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_146_2972] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_145_EN] AS [Actuarial LOB]
    ON [Actuarial LOB].ID = T.[uda_146_2973] AND [Actuarial LOB].Version_ID = T.Version_ID
