
CREATE VIEW mdm.[viw_SYSTEM_5_153_CHILDATTRIBUTES_PENDING]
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
    ,[PO_Homogeneity].Code AS [PO_Homogeneity]
    , T.[uda_153_3197] AS [PO_Homogeneity.ID]
    ,[PO_Homogeneity].MUID AS [PO_Homogeneity.MUID]
    ,[PO_Homogeneity].Name AS [PO_Homogeneity.Name]
    ,CASE WHEN T.[uda_153_3197]IS NULL THEN 0 ELSE 1 END AS [PO_Homogeneity.IsChanged]
    ,[PO_Reliability].Code AS [PO_Reliability]
    , T.[uda_153_3198] AS [PO_Reliability.ID]
    ,[PO_Reliability].MUID AS [PO_Reliability.MUID]
    ,[PO_Reliability].Name AS [PO_Reliability.Name]
    ,CASE WHEN T.[uda_153_3198]IS NULL THEN 0 ELSE 1 END AS [PO_Reliability.IsChanged]
            ,NULLIF(T.[uda_153_3199], -98765432101234567890/* @SysNull_Number */) AS [PO_ELP]
            ,CASE WHEN T.[uda_153_3199] IS NULL THEN 0 ELSE 1 END AS [PO_ELP.IsChanged]
    ,[Prod_Homogeneity].Code AS [Prod_Homogeneity]
    , T.[uda_153_3200] AS [Prod_Homogeneity.ID]
    ,[Prod_Homogeneity].MUID AS [Prod_Homogeneity.MUID]
    ,[Prod_Homogeneity].Name AS [Prod_Homogeneity.Name]
    ,CASE WHEN T.[uda_153_3200]IS NULL THEN 0 ELSE 1 END AS [Prod_Homogeneity.IsChanged]
    ,[Prod_Reliability].Code AS [Prod_Reliability]
    , T.[uda_153_3201] AS [Prod_Reliability.ID]
    ,[Prod_Reliability].MUID AS [Prod_Reliability.MUID]
    ,[Prod_Reliability].Name AS [Prod_Reliability.Name]
    ,CASE WHEN T.[uda_153_3201]IS NULL THEN 0 ELSE 1 END AS [Prod_Reliability.IsChanged]
            ,NULLIF(T.[uda_153_3202], -98765432101234567890/* @SysNull_Number */) AS [Prod_ELP]
            ,CASE WHEN T.[uda_153_3202] IS NULL THEN 0 ELSE 1 END AS [Prod_ELP.IsChanged]
    ,[Class].Code AS [Class]
    , T.[uda_153_3203] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
    ,CASE WHEN T.[uda_153_3203]IS NULL THEN 0 ELSE 1 END AS [Class.IsChanged]
FROM mdm.[tbl_5_153_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_5_153_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_5_155_EN] AS [PO_Homogeneity]
    ON [PO_Homogeneity].ID = T.[uda_153_3197] AND [PO_Homogeneity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_158_EN] AS [PO_Reliability]
    ON [PO_Reliability].ID = T.[uda_153_3198] AND [PO_Reliability].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_155_EN] AS [Prod_Homogeneity]
    ON [Prod_Homogeneity].ID = T.[uda_153_3200] AND [Prod_Homogeneity].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_158_EN] AS [Prod_Reliability]
    ON [Prod_Reliability].ID = T.[uda_153_3201] AND [Prod_Reliability].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class]
    ON [Class].ID = T.[uda_153_3203] AND [Class].Version_ID = T.Version_ID
