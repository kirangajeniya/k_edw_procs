
CREATE VIEW mdm.[viw_SYSTEM_5_159_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_159_3211], NCHAR(0) /* @SysNull_Text */) AS [State]
            ,CASE WHEN T.[uda_159_3211] IS NULL THEN 0 ELSE 1 END AS [State.IsChanged]
            ,NULLIF(T.[uda_159_3212], NCHAR(0) /* @SysNull_Text */) AS [FilingID]
            ,CASE WHEN T.[uda_159_3212] IS NULL THEN 0 ELSE 1 END AS [FilingID.IsChanged]
            ,NULLIF(T.[uda_159_3213], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [EffectiveDate]
            ,CASE WHEN T.[uda_159_3213] IS NULL THEN 0 ELSE 1 END AS [EffectiveDate.IsChanged]
            ,NULLIF(T.[uda_159_3214], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [ExpirationDate]
            ,CASE WHEN T.[uda_159_3214] IS NULL THEN 0 ELSE 1 END AS [ExpirationDate.IsChanged]
            ,NULLIF(T.[uda_159_3215], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [ReleaseDate]
            ,CASE WHEN T.[uda_159_3215] IS NULL THEN 0 ELSE 1 END AS [ReleaseDate.IsChanged]
            ,NULLIF(T.[uda_159_3216], NCHAR(0) /* @SysNull_Text */) AS [Ntm]
            ,CASE WHEN T.[uda_159_3216] IS NULL THEN 0 ELSE 1 END AS [Ntm.IsChanged]
            ,NULLIF(T.[uda_159_3217], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [AWAC_EffectiveDate]
            ,CASE WHEN T.[uda_159_3217] IS NULL THEN 0 ELSE 1 END AS [AWAC_EffectiveDate.IsChanged]
            ,NULLIF(T.[uda_159_3218], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [AWAC_ExpirationDate]
            ,CASE WHEN T.[uda_159_3218] IS NULL THEN 0 ELSE 1 END AS [AWAC_ExpirationDate.IsChanged]
FROM mdm.[tbl_5_159_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_5_159_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
