
CREATE VIEW mdm.[viw_SYSTEM_2_54_CHILDATTRIBUTES_PENDING]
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
    ,[YOA].Code AS [YOA]
    , T.[uda_54_1014] AS [YOA.ID]
    ,[YOA].MUID AS [YOA.MUID]
    ,[YOA].Name AS [YOA.Name]
    ,CASE WHEN T.[uda_54_1014]IS NULL THEN 0 ELSE 1 END AS [YOA.IsChanged]
            ,NULLIF(T.[uda_54_1015], -98765432101234567890/* @SysNull_Number */) AS [Exchange Rate]
            ,CASE WHEN T.[uda_54_1015] IS NULL THEN 0 ELSE 1 END AS [Exchange Rate.IsChanged]
    ,[Currency From].Code AS [Currency From]
    , T.[uda_54_1016] AS [Currency From.ID]
    ,[Currency From].MUID AS [Currency From.MUID]
    ,[Currency From].Name AS [Currency From.Name]
    ,CASE WHEN T.[uda_54_1016]IS NULL THEN 0 ELSE 1 END AS [Currency From.IsChanged]
    ,[Currency To].Code AS [Currency To]
    , T.[uda_54_1017] AS [Currency To.ID]
    ,[Currency To].MUID AS [Currency To.MUID]
    ,[Currency To].Name AS [Currency To.Name]
    ,CASE WHEN T.[uda_54_1017]IS NULL THEN 0 ELSE 1 END AS [Currency To.IsChanged]
FROM mdm.[tbl_2_54_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_54_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA]
    ON [YOA].ID = T.[uda_54_1014] AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency From]
    ON [Currency From].ID = T.[uda_54_1016] AND [Currency From].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency To]
    ON [Currency To].ID = T.[uda_54_1017] AND [Currency To].Version_ID = T.Version_ID
