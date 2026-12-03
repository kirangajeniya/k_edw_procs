
CREATE VIEW mdm.[viw_SYSTEM_5_153_CHILDATTRIBUTES]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ValidationStatus_ID
    ,T.ChangeTrackingMask
    ,T.LastChgTS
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
    ,[PO_Reliability].Code AS [PO_Reliability]
    , T.[uda_153_3198] AS [PO_Reliability.ID]
    ,[PO_Reliability].MUID AS [PO_Reliability.MUID]
    ,[PO_Reliability].Name AS [PO_Reliability.Name]
    ,T.[uda_153_3199] AS [PO_ELP]
    ,[Prod_Homogeneity].Code AS [Prod_Homogeneity]
    , T.[uda_153_3200] AS [Prod_Homogeneity.ID]
    ,[Prod_Homogeneity].MUID AS [Prod_Homogeneity.MUID]
    ,[Prod_Homogeneity].Name AS [Prod_Homogeneity.Name]
    ,[Prod_Reliability].Code AS [Prod_Reliability]
    , T.[uda_153_3201] AS [Prod_Reliability.ID]
    ,[Prod_Reliability].MUID AS [Prod_Reliability.MUID]
    ,[Prod_Reliability].Name AS [Prod_Reliability.Name]
    ,T.[uda_153_3202] AS [Prod_ELP]
    ,[Class].Code AS [Class]
    , T.[uda_153_3203] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
FROM mdm.[tbl_5_153_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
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
WHERE T.Status_ID = 1;
