
CREATE VIEW mdm.[viw_SYSTEM_4_149_CHILDATTRIBUTES]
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
    ,[State].Code AS [State]
    , T.[uda_149_3030] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,T.[uda_149_3031] AS [State_Filing_Sequence]
    ,T.[uda_149_3032] AS [Per_Occurrence_Limit]
    ,T.[uda_149_3033] AS [Aggregate_Limit]
    ,T.[uda_149_3034] AS [PremOps_1_ILF]
    ,T.[uda_149_3035] AS [PremOps_2_ILF]
    ,T.[uda_149_3036] AS [PremOps_3_ILF]
    ,T.[uda_149_3037] AS [Products_1_ILF]
    ,T.[uda_149_3038] AS [Products_2_ILF]
    ,T.[uda_149_3039] AS [Products_3_ILF]
FROM mdm.[tbl_4_149_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_4_150_EN] AS [State]
    ON [State].ID = T.[uda_149_3030] AND [State].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
