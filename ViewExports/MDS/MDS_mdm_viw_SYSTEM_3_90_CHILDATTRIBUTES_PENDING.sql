
CREATE VIEW mdm.[viw_SYSTEM_3_90_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_90_1672], NCHAR(0) /* @SysNull_Text */) AS [Source]
            ,CASE WHEN T.[uda_90_1672] IS NULL THEN 0 ELSE 1 END AS [Source.IsChanged]
            ,NULLIF(T.[uda_90_1673], NCHAR(0) /* @SysNull_Text */) AS [ReportingOffice]
            ,CASE WHEN T.[uda_90_1673] IS NULL THEN 0 ELSE 1 END AS [ReportingOffice.IsChanged]
            ,NULLIF(T.[uda_90_1674], NCHAR(0) /* @SysNull_Text */) AS [InsurerCode]
            ,CASE WHEN T.[uda_90_1674] IS NULL THEN 0 ELSE 1 END AS [InsurerCode.IsChanged]
            ,NULLIF(T.[uda_90_1675], NCHAR(0) /* @SysNull_Text */) AS [ProductGroup]
            ,CASE WHEN T.[uda_90_1675] IS NULL THEN 0 ELSE 1 END AS [ProductGroup.IsChanged]
            ,NULLIF(T.[uda_90_1676], NCHAR(0) /* @SysNull_Text */) AS [AccountingYear]
            ,CASE WHEN T.[uda_90_1676] IS NULL THEN 0 ELSE 1 END AS [AccountingYear.IsChanged]
            ,NULLIF(T.[uda_90_1677], NCHAR(0) /* @SysNull_Text */) AS [YOA]
            ,CASE WHEN T.[uda_90_1677] IS NULL THEN 0 ELSE 1 END AS [YOA.IsChanged]
            ,NULLIF(T.[uda_90_1678], NCHAR(0) /* @SysNull_Text */) AS [ReDirectFlag]
            ,CASE WHEN T.[uda_90_1678] IS NULL THEN 0 ELSE 1 END AS [ReDirectFlag.IsChanged]
            ,NULLIF(T.[uda_90_1679], NCHAR(0) /* @SysNull_Text */) AS [IcpFlag]
            ,CASE WHEN T.[uda_90_1679] IS NULL THEN 0 ELSE 1 END AS [IcpFlag.IsChanged]
            ,NULLIF(T.[uda_90_1680], -98765432101234567890/* @SysNull_Number */) AS [PremiumICP]
            ,CASE WHEN T.[uda_90_1680] IS NULL THEN 0 ELSE 1 END AS [PremiumICP.IsChanged]
            ,NULLIF(T.[uda_90_1681], -98765432101234567890/* @SysNull_Number */) AS [LossICP]
            ,CASE WHEN T.[uda_90_1681] IS NULL THEN 0 ELSE 1 END AS [LossICP.IsChanged]
FROM mdm.[tbl_3_90_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_90_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
