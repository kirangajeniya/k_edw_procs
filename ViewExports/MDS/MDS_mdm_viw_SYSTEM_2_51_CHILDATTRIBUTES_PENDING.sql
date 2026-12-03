
CREATE VIEW mdm.[viw_SYSTEM_2_51_CHILDATTRIBUTES_PENDING]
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
    , T.[uda_51_999] AS [YOA.ID]
    ,[YOA].MUID AS [YOA.MUID]
    ,[YOA].Name AS [YOA.Name]
    ,CASE WHEN T.[uda_51_999]IS NULL THEN 0 ELSE 1 END AS [YOA.IsChanged]
    ,[COB].Code AS [COB]
    , T.[uda_51_1000] AS [COB.ID]
    ,[COB].MUID AS [COB.MUID]
    ,[COB].Name AS [COB.Name]
    ,CASE WHEN T.[uda_51_1000]IS NULL THEN 0 ELSE 1 END AS [COB.IsChanged]
            ,NULLIF(T.[uda_51_1001], NCHAR(0) /* @SysNull_Text */) AS [Gross_Gross_Loss_Ratio]
            ,CASE WHEN T.[uda_51_1001] IS NULL THEN 0 ELSE 1 END AS [Gross_Gross_Loss_Ratio.IsChanged]
            ,NULLIF(T.[uda_51_1002], NCHAR(0) /* @SysNull_Text */) AS [Gross_Net_Loss_Ratio]
            ,CASE WHEN T.[uda_51_1002] IS NULL THEN 0 ELSE 1 END AS [Gross_Net_Loss_Ratio.IsChanged]
    ,[Department].Code AS [Department]
    , T.[uda_51_1003] AS [Department.ID]
    ,[Department].MUID AS [Department.MUID]
    ,[Department].Name AS [Department.Name]
    ,CASE WHEN T.[uda_51_1003]IS NULL THEN 0 ELSE 1 END AS [Department.IsChanged]
    ,[Product].Code AS [Product]
    , T.[uda_51_1004] AS [Product.ID]
    ,[Product].MUID AS [Product.MUID]
    ,[Product].Name AS [Product.Name]
    ,CASE WHEN T.[uda_51_1004]IS NULL THEN 0 ELSE 1 END AS [Product.IsChanged]
    ,[Line of Business].Code AS [Line of Business]
    , T.[uda_51_1005] AS [Line of Business.ID]
    ,[Line of Business].MUID AS [Line of Business.MUID]
    ,[Line of Business].Name AS [Line of Business.Name]
    ,CASE WHEN T.[uda_51_1005]IS NULL THEN 0 ELSE 1 END AS [Line of Business.IsChanged]
    ,[Lloyds Planning Class].Code AS [Lloyds Planning Class]
    , T.[uda_51_1006] AS [Lloyds Planning Class.ID]
    ,[Lloyds Planning Class].MUID AS [Lloyds Planning Class.MUID]
    ,[Lloyds Planning Class].Name AS [Lloyds Planning Class.Name]
    ,CASE WHEN T.[uda_51_1006]IS NULL THEN 0 ELSE 1 END AS [Lloyds Planning Class.IsChanged]
FROM mdm.[tbl_2_51_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_51_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA]
    ON [YOA].ID = T.[uda_51_999] AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [COB]
    ON [COB].ID = T.[uda_51_1000] AND [COB].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department]
    ON [Department].ID = T.[uda_51_1003] AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_56_EN] AS [Product]
    ON [Product].ID = T.[uda_51_1004] AND [Product].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business]
    ON [Line of Business].ID = T.[uda_51_1005] AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_53_EN] AS [Lloyds Planning Class]
    ON [Lloyds Planning Class].ID = T.[uda_51_1006] AND [Lloyds Planning Class].Version_ID = T.Version_ID
