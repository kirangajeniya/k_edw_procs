
CREATE VIEW mdm.[viw_SYSTEM_2_119_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_119_2292], NCHAR(0) /* @SysNull_Text */) AS [UMR]
            ,CASE WHEN T.[uda_119_2292] IS NULL THEN 0 ELSE 1 END AS [UMR.IsChanged]
            ,NULLIF(T.[uda_119_2293], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [OrigSgngDate]
            ,CASE WHEN T.[uda_119_2293] IS NULL THEN 0 ELSE 1 END AS [OrigSgngDate.IsChanged]
            ,NULLIF(T.[uda_119_2294], -98765432101234567890/* @SysNull_Number */) AS [OrigSgngNmbr]
            ,CASE WHEN T.[uda_119_2294] IS NULL THEN 0 ELSE 1 END AS [OrigSgngNmbr.IsChanged]
            ,NULLIF(T.[uda_119_2295], NCHAR(0) /* @SysNull_Text */) AS [TransStatus]
            ,CASE WHEN T.[uda_119_2295] IS NULL THEN 0 ELSE 1 END AS [TransStatus.IsChanged]
            ,NULLIF(T.[uda_119_2296], NCHAR(0) /* @SysNull_Text */) AS [InsuranceType]
            ,CASE WHEN T.[uda_119_2296] IS NULL THEN 0 ELSE 1 END AS [InsuranceType.IsChanged]
            ,NULLIF(T.[uda_119_2297], NCHAR(0) /* @SysNull_Text */) AS [RiskCtryCode]
            ,CASE WHEN T.[uda_119_2297] IS NULL THEN 0 ELSE 1 END AS [RiskCtryCode.IsChanged]
            ,NULLIF(T.[uda_119_2298], NCHAR(0) /* @SysNull_Text */) AS [InsdDomCtryCode]
            ,CASE WHEN T.[uda_119_2298] IS NULL THEN 0 ELSE 1 END AS [InsdDomCtryCode.IsChanged]
            ,NULLIF(T.[uda_119_2299], NCHAR(0) /* @SysNull_Text */) AS [BrkrName]
            ,CASE WHEN T.[uda_119_2299] IS NULL THEN 0 ELSE 1 END AS [BrkrName.IsChanged]
            ,NULLIF(T.[uda_119_2300], NCHAR(0) /* @SysNull_Text */) AS [FILCode]
            ,CASE WHEN T.[uda_119_2300] IS NULL THEN 0 ELSE 1 END AS [FILCode.IsChanged]
            ,NULLIF(T.[uda_119_2301], NCHAR(0) /* @SysNull_Text */) AS [BRKRPOLREF]
            ,CASE WHEN T.[uda_119_2301] IS NULL THEN 0 ELSE 1 END AS [BRKRPOLREF.IsChanged]
            ,NULLIF(T.[uda_119_2302], NCHAR(0) /* @SysNull_Text */) AS [CarrierRef]
            ,CASE WHEN T.[uda_119_2302] IS NULL THEN 0 ELSE 1 END AS [CarrierRef.IsChanged]
            ,NULLIF(T.[uda_119_2303], NCHAR(0) /* @SysNull_Text */) AS [MethodOfPlacement]
            ,CASE WHEN T.[uda_119_2303] IS NULL THEN 0 ELSE 1 END AS [MethodOfPlacement.IsChanged]
            ,NULLIF(T.[uda_119_2304], NCHAR(0) /* @SysNull_Text */) AS [CoverholderName]
            ,CASE WHEN T.[uda_119_2304] IS NULL THEN 0 ELSE 1 END AS [CoverholderName.IsChanged]
            ,NULLIF(T.[uda_119_2305], NCHAR(0) /* @SysNull_Text */) AS [CoverholderPIN]
            ,CASE WHEN T.[uda_119_2305] IS NULL THEN 0 ELSE 1 END AS [CoverholderPIN.IsChanged]
            ,NULLIF(T.[uda_119_2306], NCHAR(0) /* @SysNull_Text */) AS [SvcCoInd]
            ,CASE WHEN T.[uda_119_2306] IS NULL THEN 0 ELSE 1 END AS [SvcCoInd.IsChanged]
            ,NULLIF(T.[uda_119_2307], NCHAR(0) /* @SysNull_Text */) AS [DataSource]
            ,CASE WHEN T.[uda_119_2307] IS NULL THEN 0 ELSE 1 END AS [DataSource.IsChanged]
            ,NULLIF(T.[uda_119_2308], NCHAR(0) /* @SysNull_Text */) AS [LeadFollow]
            ,CASE WHEN T.[uda_119_2308] IS NULL THEN 0 ELSE 1 END AS [LeadFollow.IsChanged]
            ,NULLIF(T.[uda_119_2309], -98765432101234567890/* @SysNull_Number */) AS [OrigSynd]
            ,CASE WHEN T.[uda_119_2309] IS NULL THEN 0 ELSE 1 END AS [OrigSynd.IsChanged]
FROM mdm.[tbl_2_119_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_119_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
