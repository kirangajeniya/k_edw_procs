
CREATE VIEW mdm.[viw_SYSTEM_2_73_CHILDATTRIBUTES_PENDING]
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
    , T.[uda_73_1343] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,CASE WHEN T.[uda_73_1343]IS NULL THEN 0 ELSE 1 END AS [Lloyds Risk Code.IsChanged]
    ,[Lloyds Method of Placement].Code AS [Lloyds Method of Placement]
    , T.[uda_73_1344] AS [Lloyds Method of Placement.ID]
    ,[Lloyds Method of Placement].MUID AS [Lloyds Method of Placement.MUID]
    ,[Lloyds Method of Placement].Name AS [Lloyds Method of Placement.Name]
    ,CASE WHEN T.[uda_73_1344]IS NULL THEN 0 ELSE 1 END AS [Lloyds Method of Placement.IsChanged]
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_73_1345] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
    ,CASE WHEN T.[uda_73_1345]IS NULL THEN 0 ELSE 1 END AS [Solvency Class.IsChanged]
FROM mdm.[tbl_2_73_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_73_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_73_1343] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_72_EN] AS [Lloyds Method of Placement]
    ON [Lloyds Method of Placement].ID = T.[uda_73_1344] AND [Lloyds Method of Placement].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_73_1345] AND [Solvency Class].Version_ID = T.Version_ID
