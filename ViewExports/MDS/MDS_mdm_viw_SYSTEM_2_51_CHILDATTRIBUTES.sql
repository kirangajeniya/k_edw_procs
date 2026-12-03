
CREATE VIEW mdm.[viw_SYSTEM_2_51_CHILDATTRIBUTES]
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
    ,[YOA].Code AS [YOA]
    , T.[uda_51_999] AS [YOA.ID]
    ,[YOA].MUID AS [YOA.MUID]
    ,[YOA].Name AS [YOA.Name]
    ,[COB].Code AS [COB]
    , T.[uda_51_1000] AS [COB.ID]
    ,[COB].MUID AS [COB.MUID]
    ,[COB].Name AS [COB.Name]
    ,T.[uda_51_1001] AS [Gross_Gross_Loss_Ratio]
    ,T.[uda_51_1002] AS [Gross_Net_Loss_Ratio]
    ,[Department].Code AS [Department]
    , T.[uda_51_1003] AS [Department.ID]
    ,[Department].MUID AS [Department.MUID]
    ,[Department].Name AS [Department.Name]
    ,[Product].Code AS [Product]
    , T.[uda_51_1004] AS [Product.ID]
    ,[Product].MUID AS [Product.MUID]
    ,[Product].Name AS [Product.Name]
    ,[Line of Business].Code AS [Line of Business]
    , T.[uda_51_1005] AS [Line of Business.ID]
    ,[Line of Business].MUID AS [Line of Business.MUID]
    ,[Line of Business].Name AS [Line of Business.Name]
    ,[Lloyds Planning Class].Code AS [Lloyds Planning Class]
    , T.[uda_51_1006] AS [Lloyds Planning Class.ID]
    ,[Lloyds Planning Class].MUID AS [Lloyds Planning Class.MUID]
    ,[Lloyds Planning Class].Name AS [Lloyds Planning Class.Name]
FROM mdm.[tbl_2_51_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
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
WHERE T.Status_ID = 1;
