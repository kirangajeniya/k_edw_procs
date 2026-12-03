
CREATE VIEW mdm.[viw_SYSTEM_2_45_CHILDATTRIBUTES_PENDING]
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
    ,[Lloyds_AW_Distribution_Channel].Code AS [Lloyds_AW_Distribution_Channel]
    , T.[uda_45_987] AS [Lloyds_AW_Distribution_Channel.ID]
    ,[Lloyds_AW_Distribution_Channel].MUID AS [Lloyds_AW_Distribution_Channel.MUID]
    ,[Lloyds_AW_Distribution_Channel].Name AS [Lloyds_AW_Distribution_Channel.Name]
    ,CASE WHEN T.[uda_45_987]IS NULL THEN 0 ELSE 1 END AS [Lloyds_AW_Distribution_Channel.IsChanged]
    ,[Lloyds_PMD_Distribution_Channel].Code AS [Lloyds_PMD_Distribution_Channel]
    , T.[uda_45_988] AS [Lloyds_PMD_Distribution_Channel.ID]
    ,[Lloyds_PMD_Distribution_Channel].MUID AS [Lloyds_PMD_Distribution_Channel.MUID]
    ,[Lloyds_PMD_Distribution_Channel].Name AS [Lloyds_PMD_Distribution_Channel.Name]
    ,CASE WHEN T.[uda_45_988]IS NULL THEN 0 ELSE 1 END AS [Lloyds_PMD_Distribution_Channel.IsChanged]
    ,[Branch Group].Code AS [Branch Group]
    , T.[uda_45_989] AS [Branch Group.ID]
    ,[Branch Group].MUID AS [Branch Group.MUID]
    ,[Branch Group].Name AS [Branch Group.Name]
    ,CASE WHEN T.[uda_45_989]IS NULL THEN 0 ELSE 1 END AS [Branch Group.IsChanged]
    ,[Segment].Code AS [Segment]
    , T.[uda_45_990] AS [Segment.ID]
    ,[Segment].MUID AS [Segment.MUID]
    ,[Segment].Name AS [Segment.Name]
    ,CASE WHEN T.[uda_45_990]IS NULL THEN 0 ELSE 1 END AS [Segment.IsChanged]
    ,[Sun Ledger].Code AS [Sun Ledger]
    , T.[uda_45_1304] AS [Sun Ledger.ID]
    ,[Sun Ledger].MUID AS [Sun Ledger.MUID]
    ,[Sun Ledger].Name AS [Sun Ledger.Name]
    ,CASE WHEN T.[uda_45_1304]IS NULL THEN 0 ELSE 1 END AS [Sun Ledger.IsChanged]
    ,[Location].Code AS [Location]
    , T.[uda_45_1305] AS [Location.ID]
    ,[Location].MUID AS [Location.MUID]
    ,[Location].Name AS [Location.Name]
    ,CASE WHEN T.[uda_45_1305]IS NULL THEN 0 ELSE 1 END AS [Location.IsChanged]
    ,[Legal Entity].Code AS [Legal Entity]
    , T.[uda_45_1787] AS [Legal Entity.ID]
    ,[Legal Entity].MUID AS [Legal Entity.MUID]
    ,[Legal Entity].Name AS [Legal Entity.Name]
    ,CASE WHEN T.[uda_45_1787]IS NULL THEN 0 ELSE 1 END AS [Legal Entity.IsChanged]
FROM mdm.[tbl_2_45_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_45_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_13_EN] AS [Lloyds_AW_Distribution_Channel]
    ON [Lloyds_AW_Distribution_Channel].ID = T.[uda_45_987] AND [Lloyds_AW_Distribution_Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_13_EN] AS [Lloyds_PMD_Distribution_Channel]
    ON [Lloyds_PMD_Distribution_Channel].ID = T.[uda_45_988] AND [Lloyds_PMD_Distribution_Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_46_EN] AS [Branch Group]
    ON [Branch Group].ID = T.[uda_45_989] AND [Branch Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_57_EN] AS [Segment]
    ON [Segment].ID = T.[uda_45_990] AND [Segment].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_71_EN] AS [Sun Ledger]
    ON [Sun Ledger].ID = T.[uda_45_1304] AND [Sun Ledger].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_61_EN] AS [Location]
    ON [Location].ID = T.[uda_45_1305] AND [Location].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_94_EN] AS [Legal Entity]
    ON [Legal Entity].ID = T.[uda_45_1787] AND [Legal Entity].Version_ID = T.Version_ID
