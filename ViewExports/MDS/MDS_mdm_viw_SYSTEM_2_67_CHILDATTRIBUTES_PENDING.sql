
CREATE VIEW mdm.[viw_SYSTEM_2_67_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_67_1241], NCHAR(0) /* @SysNull_Text */) AS [PIN]
            ,CASE WHEN T.[uda_67_1241] IS NULL THEN 0 ELSE 1 END AS [PIN.IsChanged]
            ,NULLIF(T.[uda_67_1242], NCHAR(0) /* @SysNull_Text */) AS [Address]
            ,CASE WHEN T.[uda_67_1242] IS NULL THEN 0 ELSE 1 END AS [Address.IsChanged]
            ,NULLIF(T.[uda_67_1243], NCHAR(0) /* @SysNull_Text */) AS [Country]
            ,CASE WHEN T.[uda_67_1243] IS NULL THEN 0 ELSE 1 END AS [Country.IsChanged]
            ,NULLIF(T.[uda_67_1248], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Accounting Period To]
            ,CASE WHEN T.[uda_67_1248] IS NULL THEN 0 ELSE 1 END AS [Accounting Period To.IsChanged]
            ,NULLIF(T.[uda_67_1249], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Accounts Review]
            ,CASE WHEN T.[uda_67_1249] IS NULL THEN 0 ELSE 1 END AS [Accounts Review.IsChanged]
            ,NULLIF(T.[uda_67_1246], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Annual Compliance]
            ,CASE WHEN T.[uda_67_1246] IS NULL THEN 0 ELSE 1 END AS [Annual Compliance.IsChanged]
            ,NULLIF(T.[uda_67_1244], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Professional Indemnity]
            ,CASE WHEN T.[uda_67_1244] IS NULL THEN 0 ELSE 1 END AS [Professional Indemnity.IsChanged]
            ,NULLIF(T.[uda_67_1251], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Anti-Corruption Cert]
            ,CASE WHEN T.[uda_67_1251] IS NULL THEN 0 ELSE 1 END AS [Anti-Corruption Cert.IsChanged]
            ,NULLIF(T.[uda_67_1255], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Audit]
            ,CASE WHEN T.[uda_67_1255] IS NULL THEN 0 ELSE 1 END AS [Audit.IsChanged]
            ,NULLIF(T.[uda_67_1250], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Mid-Term Review]
            ,CASE WHEN T.[uda_67_1250] IS NULL THEN 0 ELSE 1 END AS [Mid-Term Review.IsChanged]
    ,[Accounts Rating].Code AS [Accounts Rating]
    , T.[uda_67_1597] AS [Accounts Rating.ID]
    ,[Accounts Rating].MUID AS [Accounts Rating.MUID]
    ,[Accounts Rating].Name AS [Accounts Rating.Name]
    ,CASE WHEN T.[uda_67_1597]IS NULL THEN 0 ELSE 1 END AS [Accounts Rating.IsChanged]
FROM mdm.[tbl_2_67_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_67_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_86_EN] AS [Accounts Rating]
    ON [Accounts Rating].ID = T.[uda_67_1597] AND [Accounts Rating].Version_ID = T.Version_ID
