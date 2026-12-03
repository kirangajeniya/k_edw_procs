
CREATE VIEW mdm.[viw_SYSTEM_4_149_CHILDATTRIBUTES_PENDING]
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
    ,[State].Code AS [State]
    , T.[uda_149_3030] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,CASE WHEN T.[uda_149_3030]IS NULL THEN 0 ELSE 1 END AS [State.IsChanged]
            ,NULLIF(T.[uda_149_3031], -98765432101234567890/* @SysNull_Number */) AS [State_Filing_Sequence]
            ,CASE WHEN T.[uda_149_3031] IS NULL THEN 0 ELSE 1 END AS [State_Filing_Sequence.IsChanged]
            ,NULLIF(T.[uda_149_3032], -98765432101234567890/* @SysNull_Number */) AS [Per_Occurrence_Limit]
            ,CASE WHEN T.[uda_149_3032] IS NULL THEN 0 ELSE 1 END AS [Per_Occurrence_Limit.IsChanged]
            ,NULLIF(T.[uda_149_3033], -98765432101234567890/* @SysNull_Number */) AS [Aggregate_Limit]
            ,CASE WHEN T.[uda_149_3033] IS NULL THEN 0 ELSE 1 END AS [Aggregate_Limit.IsChanged]
            ,NULLIF(T.[uda_149_3034], -98765432101234567890/* @SysNull_Number */) AS [PremOps_1_ILF]
            ,CASE WHEN T.[uda_149_3034] IS NULL THEN 0 ELSE 1 END AS [PremOps_1_ILF.IsChanged]
            ,NULLIF(T.[uda_149_3035], -98765432101234567890/* @SysNull_Number */) AS [PremOps_2_ILF]
            ,CASE WHEN T.[uda_149_3035] IS NULL THEN 0 ELSE 1 END AS [PremOps_2_ILF.IsChanged]
            ,NULLIF(T.[uda_149_3036], -98765432101234567890/* @SysNull_Number */) AS [PremOps_3_ILF]
            ,CASE WHEN T.[uda_149_3036] IS NULL THEN 0 ELSE 1 END AS [PremOps_3_ILF.IsChanged]
            ,NULLIF(T.[uda_149_3037], -98765432101234567890/* @SysNull_Number */) AS [Products_1_ILF]
            ,CASE WHEN T.[uda_149_3037] IS NULL THEN 0 ELSE 1 END AS [Products_1_ILF.IsChanged]
            ,NULLIF(T.[uda_149_3038], -98765432101234567890/* @SysNull_Number */) AS [Products_2_ILF]
            ,CASE WHEN T.[uda_149_3038] IS NULL THEN 0 ELSE 1 END AS [Products_2_ILF.IsChanged]
            ,NULLIF(T.[uda_149_3039], -98765432101234567890/* @SysNull_Number */) AS [Products_3_ILF]
            ,CASE WHEN T.[uda_149_3039] IS NULL THEN 0 ELSE 1 END AS [Products_3_ILF.IsChanged]
FROM mdm.[tbl_4_149_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_4_149_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_4_150_EN] AS [State]
    ON [State].ID = T.[uda_149_3030] AND [State].Version_ID = T.Version_ID
