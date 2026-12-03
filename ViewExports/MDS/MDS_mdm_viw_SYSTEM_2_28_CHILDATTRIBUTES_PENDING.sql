
CREATE VIEW mdm.[viw_SYSTEM_2_28_CHILDATTRIBUTES_PENDING]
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
    ,[Distribution Channel].Code AS [Distribution Channel]
    , T.[uda_28_530] AS [Distribution Channel.ID]
    ,[Distribution Channel].MUID AS [Distribution Channel.MUID]
    ,[Distribution Channel].Name AS [Distribution Channel.Name]
    ,CASE WHEN T.[uda_28_530]IS NULL THEN 0 ELSE 1 END AS [Distribution Channel.IsChanged]
    ,[Class of Business].Code AS [Class of Business]
    , T.[uda_28_531] AS [Class of Business.ID]
    ,[Class of Business].MUID AS [Class of Business.MUID]
    ,[Class of Business].Name AS [Class of Business.Name]
    ,CASE WHEN T.[uda_28_531]IS NULL THEN 0 ELSE 1 END AS [Class of Business.IsChanged]
    ,[T2 Line of Business].Code AS [T2 Line of Business]
    , T.[uda_28_532] AS [T2 Line of Business.ID]
    ,[T2 Line of Business].MUID AS [T2 Line of Business.MUID]
    ,[T2 Line of Business].Name AS [T2 Line of Business.Name]
    ,CASE WHEN T.[uda_28_532]IS NULL THEN 0 ELSE 1 END AS [T2 Line of Business.IsChanged]
    ,[Year of Account].Code AS [Year of Account]
    , T.[uda_28_533] AS [Year of Account.ID]
    ,[Year of Account].MUID AS [Year of Account.MUID]
    ,[Year of Account].Name AS [Year of Account.Name]
    ,CASE WHEN T.[uda_28_533]IS NULL THEN 0 ELSE 1 END AS [Year of Account.IsChanged]
            ,NULLIF(T.[uda_28_535], -98765432101234567890/* @SysNull_Number */) AS [Gross Ultimate Loss Ratio]
            ,CASE WHEN T.[uda_28_535] IS NULL THEN 0 ELSE 1 END AS [Gross Ultimate Loss Ratio.IsChanged]
            ,NULLIF(T.[uda_28_536], -98765432101234567890/* @SysNull_Number */) AS [ULAE Percent]
            ,CASE WHEN T.[uda_28_536] IS NULL THEN 0 ELSE 1 END AS [ULAE Percent.IsChanged]
            ,NULLIF(T.[uda_28_534], -98765432101234567890/* @SysNull_Number */) AS [Paid ULAE Percent]
            ,CASE WHEN T.[uda_28_534] IS NULL THEN 0 ELSE 1 END AS [Paid ULAE Percent.IsChanged]
FROM mdm.[tbl_2_28_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_28_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_13_EN] AS [Distribution Channel]
    ON [Distribution Channel].ID = T.[uda_28_530] AND [Distribution Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class of Business]
    ON [Class of Business].ID = T.[uda_28_531] AND [Class of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_24_EN] AS [T2 Line of Business]
    ON [T2 Line of Business].ID = T.[uda_28_532] AND [T2 Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year of Account]
    ON [Year of Account].ID = T.[uda_28_533] AND [Year of Account].Version_ID = T.Version_ID
