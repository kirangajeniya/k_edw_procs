
CREATE VIEW mdm.[viw_SYSTEM_2_8_CHILDATTRIBUTES_PENDING]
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
    ,[Currency].Code AS [Currency]
    , T.[uda_8_497] AS [Currency.ID]
    ,[Currency].MUID AS [Currency.MUID]
    ,[Currency].Name AS [Currency.Name]
    ,CASE WHEN T.[uda_8_497]IS NULL THEN 0 ELSE 1 END AS [Currency.IsChanged]
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_8_498] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,CASE WHEN T.[uda_8_498]IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
            ,NULLIF(T.[uda_8_499], -98765432101234567890/* @SysNull_Number */) AS [Claim Provision Discount Factor]
            ,CASE WHEN T.[uda_8_499] IS NULL THEN 0 ELSE 1 END AS [Claim Provision Discount Factor.IsChanged]
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_8_496] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
    ,CASE WHEN T.[uda_8_496]IS NULL THEN 0 ELSE 1 END AS [Solvency Class.IsChanged]
FROM mdm.[tbl_2_8_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_8_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency]
    ON [Currency].ID = T.[uda_8_497] AND [Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_8_498] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_8_496] AND [Solvency Class].Version_ID = T.Version_ID
