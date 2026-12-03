
CREATE VIEW mdm.[viw_SYSTEM_2_45_CHILDATTRIBUTES]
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
    ,[Lloyds_AW_Distribution_Channel].Code AS [Lloyds_AW_Distribution_Channel]
    , T.[uda_45_987] AS [Lloyds_AW_Distribution_Channel.ID]
    ,[Lloyds_AW_Distribution_Channel].MUID AS [Lloyds_AW_Distribution_Channel.MUID]
    ,[Lloyds_AW_Distribution_Channel].Name AS [Lloyds_AW_Distribution_Channel.Name]
    ,[Lloyds_PMD_Distribution_Channel].Code AS [Lloyds_PMD_Distribution_Channel]
    , T.[uda_45_988] AS [Lloyds_PMD_Distribution_Channel.ID]
    ,[Lloyds_PMD_Distribution_Channel].MUID AS [Lloyds_PMD_Distribution_Channel.MUID]
    ,[Lloyds_PMD_Distribution_Channel].Name AS [Lloyds_PMD_Distribution_Channel.Name]
    ,[Branch Group].Code AS [Branch Group]
    , T.[uda_45_989] AS [Branch Group.ID]
    ,[Branch Group].MUID AS [Branch Group.MUID]
    ,[Branch Group].Name AS [Branch Group.Name]
    ,[Segment].Code AS [Segment]
    , T.[uda_45_990] AS [Segment.ID]
    ,[Segment].MUID AS [Segment.MUID]
    ,[Segment].Name AS [Segment.Name]
    ,[Sun Ledger].Code AS [Sun Ledger]
    , T.[uda_45_1304] AS [Sun Ledger.ID]
    ,[Sun Ledger].MUID AS [Sun Ledger.MUID]
    ,[Sun Ledger].Name AS [Sun Ledger.Name]
    ,[Location].Code AS [Location]
    , T.[uda_45_1305] AS [Location.ID]
    ,[Location].MUID AS [Location.MUID]
    ,[Location].Name AS [Location.Name]
    ,[Legal Entity].Code AS [Legal Entity]
    , T.[uda_45_1787] AS [Legal Entity.ID]
    ,[Legal Entity].MUID AS [Legal Entity.MUID]
    ,[Legal Entity].Name AS [Legal Entity.Name]
FROM mdm.[tbl_2_45_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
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
WHERE T.Status_ID = 1;
