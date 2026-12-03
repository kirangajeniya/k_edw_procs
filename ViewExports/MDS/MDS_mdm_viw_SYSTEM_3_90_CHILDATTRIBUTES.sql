
CREATE VIEW mdm.[viw_SYSTEM_3_90_CHILDATTRIBUTES]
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
    ,T.[uda_90_1672] AS [Source]
    ,T.[uda_90_1673] AS [ReportingOffice]
    ,T.[uda_90_1674] AS [InsurerCode]
    ,T.[uda_90_1675] AS [ProductGroup]
    ,T.[uda_90_1676] AS [AccountingYear]
    ,T.[uda_90_1677] AS [YOA]
    ,T.[uda_90_1678] AS [ReDirectFlag]
    ,T.[uda_90_1679] AS [IcpFlag]
    ,T.[uda_90_1680] AS [PremiumICP]
    ,T.[uda_90_1681] AS [LossICP]
FROM mdm.[tbl_3_90_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
