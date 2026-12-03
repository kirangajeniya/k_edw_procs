
CREATE VIEW mdm.[viw_SYSTEM_2_141_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_141_2837], NCHAR(0) /* @SysNull_Text */) AS [External ID]
            ,CASE WHEN T.[uda_141_2837] IS NULL THEN 0 ELSE 1 END AS [External ID.IsChanged]
            ,NULLIF(T.[uda_141_2838], NCHAR(0) /* @SysNull_Text */) AS [City]
            ,CASE WHEN T.[uda_141_2838] IS NULL THEN 0 ELSE 1 END AS [City.IsChanged]
    ,[State].Code AS [State]
    , T.[uda_141_2839] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,CASE WHEN T.[uda_141_2839]IS NULL THEN 0 ELSE 1 END AS [State.IsChanged]
    ,[Country].Code AS [Country]
    , T.[uda_141_2840] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,CASE WHEN T.[uda_141_2840]IS NULL THEN 0 ELSE 1 END AS [Country.IsChanged]
    ,[Region].Code AS [Region]
    , T.[uda_141_2841] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
    ,CASE WHEN T.[uda_141_2841]IS NULL THEN 0 ELSE 1 END AS [Region.IsChanged]
            ,NULLIF(T.[uda_141_2842], -98765432101234567890/* @SysNull_Number */) AS [NAIC Industry Code]
            ,CASE WHEN T.[uda_141_2842] IS NULL THEN 0 ELSE 1 END AS [NAIC Industry Code.IsChanged]
    ,[Organization Type].Code AS [Organization Type]
    , T.[uda_141_2843] AS [Organization Type.ID]
    ,[Organization Type].MUID AS [Organization Type.MUID]
    ,[Organization Type].Name AS [Organization Type.Name]
    ,CASE WHEN T.[uda_141_2843]IS NULL THEN 0 ELSE 1 END AS [Organization Type.IsChanged]
            ,NULLIF(T.[uda_141_2844], -98765432101234567890/* @SysNull_Number */) AS [Market Cap USD]
            ,CASE WHEN T.[uda_141_2844] IS NULL THEN 0 ELSE 1 END AS [Market Cap USD.IsChanged]
            ,NULLIF(T.[uda_141_2845], -98765432101234567890/* @SysNull_Number */) AS [Annual Revenue USD]
            ,CASE WHEN T.[uda_141_2845] IS NULL THEN 0 ELSE 1 END AS [Annual Revenue USD.IsChanged]
            ,NULLIF(T.[uda_141_2846], -98765432101234567890/* @SysNull_Number */) AS [Employee Count]
            ,CASE WHEN T.[uda_141_2846] IS NULL THEN 0 ELSE 1 END AS [Employee Count.IsChanged]
            ,NULLIF(T.[uda_141_2847], -98765432101234567890/* @SysNull_Number */) AS [Assets USD]
            ,CASE WHEN T.[uda_141_2847] IS NULL THEN 0 ELSE 1 END AS [Assets USD.IsChanged]
            ,NULLIF(T.[uda_141_2848], NCHAR(0) /* @SysNull_Text */) AS [Website]
            ,CASE WHEN T.[uda_141_2848] IS NULL THEN 0 ELSE 1 END AS [Website.IsChanged]
            ,NULLIF(T.[uda_141_2849], -98765432101234567890/* @SysNull_Number */) AS [Year Founded]
            ,CASE WHEN T.[uda_141_2849] IS NULL THEN 0 ELSE 1 END AS [Year Founded.IsChanged]
    ,[D&B Payment Score].Code AS [D&B Payment Score]
    , T.[uda_141_2850] AS [D&B Payment Score.ID]
    ,[D&B Payment Score].MUID AS [D&B Payment Score.MUID]
    ,[D&B Payment Score].Name AS [D&B Payment Score.Name]
    ,CASE WHEN T.[uda_141_2850]IS NULL THEN 0 ELSE 1 END AS [D&B Payment Score.IsChanged]
            ,NULLIF(T.[uda_141_2851], NCHAR(0) /* @SysNull_Text */) AS [External Data Source]
            ,CASE WHEN T.[uda_141_2851] IS NULL THEN 0 ELSE 1 END AS [External Data Source.IsChanged]
            ,NULLIF(T.[uda_141_2852], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Extraction Date]
            ,CASE WHEN T.[uda_141_2852] IS NULL THEN 0 ELSE 1 END AS [Extraction Date.IsChanged]
            ,NULLIF(T.[uda_141_2853], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_141_2853] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_2_141_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_141_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_132_EN] AS [State]
    ON [State].ID = T.[uda_141_2839] AND [State].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_130_EN] AS [Country]
    ON [Country].ID = T.[uda_141_2840] AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_131_EN] AS [Region]
    ON [Region].ID = T.[uda_141_2841] AND [Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_134_EN] AS [Organization Type]
    ON [Organization Type].ID = T.[uda_141_2843] AND [Organization Type].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_142_EN] AS [D&B Payment Score]
    ON [D&B Payment Score].ID = T.[uda_141_2850] AND [D&B Payment Score].Version_ID = T.Version_ID
