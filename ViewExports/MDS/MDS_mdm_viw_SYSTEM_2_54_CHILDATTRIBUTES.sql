
CREATE VIEW mdm.[viw_SYSTEM_2_54_CHILDATTRIBUTES]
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
    , T.[uda_54_1014] AS [YOA.ID]
    ,[YOA].MUID AS [YOA.MUID]
    ,[YOA].Name AS [YOA.Name]
    ,T.[uda_54_1015] AS [Exchange Rate]
    ,[Currency From].Code AS [Currency From]
    , T.[uda_54_1016] AS [Currency From.ID]
    ,[Currency From].MUID AS [Currency From.MUID]
    ,[Currency From].Name AS [Currency From.Name]
    ,[Currency To].Code AS [Currency To]
    , T.[uda_54_1017] AS [Currency To.ID]
    ,[Currency To].MUID AS [Currency To.MUID]
    ,[Currency To].Name AS [Currency To.Name]
FROM mdm.[tbl_2_54_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [YOA]
    ON [YOA].ID = T.[uda_54_1014] AND [YOA].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency From]
    ON [Currency From].ID = T.[uda_54_1016] AND [Currency From].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency To]
    ON [Currency To].ID = T.[uda_54_1017] AND [Currency To].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
