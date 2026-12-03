
CREATE VIEW mdm.[viw_SYSTEM_3_82_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_82_1506], NCHAR(0) /* @SysNull_Text */) AS [Section Reference]
            ,CASE WHEN T.[uda_82_1506] IS NULL THEN 0 ELSE 1 END AS [Section Reference.IsChanged]
            ,NULLIF(T.[uda_82_1507], -98765432101234567890/* @SysNull_Number */) AS [Installment Key - Optional]
            ,CASE WHEN T.[uda_82_1507] IS NULL THEN 0 ELSE 1 END AS [Installment Key - Optional.IsChanged]
    ,[Credit Control Write Off Reason].Code AS [Credit Control Write Off Reason]
    , T.[uda_82_1508] AS [Credit Control Write Off Reason.ID]
    ,[Credit Control Write Off Reason].MUID AS [Credit Control Write Off Reason.MUID]
    ,[Credit Control Write Off Reason].Name AS [Credit Control Write Off Reason.Name]
    ,CASE WHEN T.[uda_82_1508]IS NULL THEN 0 ELSE 1 END AS [Credit Control Write Off Reason.IsChanged]
            ,NULLIF(T.[uda_82_1509], NCHAR(0) /* @SysNull_Text */) AS [Comments - Optional]
            ,CASE WHEN T.[uda_82_1509] IS NULL THEN 0 ELSE 1 END AS [Comments - Optional.IsChanged]
            ,NULLIF(T.[uda_82_1633], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Date Written Off]
            ,CASE WHEN T.[uda_82_1633] IS NULL THEN 0 ELSE 1 END AS [Date Written Off.IsChanged]
            ,NULLIF(T.[uda_82_2153], NCHAR(0) /* @SysNull_Text */) AS [Write Off CCY Code]
            ,CASE WHEN T.[uda_82_2153] IS NULL THEN 0 ELSE 1 END AS [Write Off CCY Code.IsChanged]
            ,NULLIF(T.[uda_82_2154], -98765432101234567890/* @SysNull_Number */) AS [Write Off Amount (Original)]
            ,CASE WHEN T.[uda_82_2154] IS NULL THEN 0 ELSE 1 END AS [Write Off Amount (Original).IsChanged]
            ,NULLIF(T.[uda_82_2155], -98765432101234567890/* @SysNull_Number */) AS [Write Off Amount (USD)]
            ,CASE WHEN T.[uda_82_2155] IS NULL THEN 0 ELSE 1 END AS [Write Off Amount (USD).IsChanged]
FROM mdm.[tbl_3_82_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_82_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_3_81_EN] AS [Credit Control Write Off Reason]
    ON [Credit Control Write Off Reason].ID = T.[uda_82_1508] AND [Credit Control Write Off Reason].Version_ID = T.Version_ID
