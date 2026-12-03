
CREATE VIEW mdm.[viw_SYSTEM_2_141_CHILDATTRIBUTES]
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
    ,T.[uda_141_2837] AS [External ID]
    ,T.[uda_141_2838] AS [City]
    ,[State].Code AS [State]
    , T.[uda_141_2839] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,[Country].Code AS [Country]
    , T.[uda_141_2840] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,[Region].Code AS [Region]
    , T.[uda_141_2841] AS [Region.ID]
    ,[Region].MUID AS [Region.MUID]
    ,[Region].Name AS [Region.Name]
    ,T.[uda_141_2842] AS [NAIC Industry Code]
    ,[Organization Type].Code AS [Organization Type]
    , T.[uda_141_2843] AS [Organization Type.ID]
    ,[Organization Type].MUID AS [Organization Type.MUID]
    ,[Organization Type].Name AS [Organization Type.Name]
    ,T.[uda_141_2844] AS [Market Cap USD]
    ,T.[uda_141_2845] AS [Annual Revenue USD]
    ,T.[uda_141_2846] AS [Employee Count]
    ,T.[uda_141_2847] AS [Assets USD]
    ,T.[uda_141_2848] AS [Website]
    ,T.[uda_141_2849] AS [Year Founded]
    ,[D&B Payment Score].Code AS [D&B Payment Score]
    , T.[uda_141_2850] AS [D&B Payment Score.ID]
    ,[D&B Payment Score].MUID AS [D&B Payment Score.MUID]
    ,[D&B Payment Score].Name AS [D&B Payment Score.Name]
    ,T.[uda_141_2851] AS [External Data Source]
    ,T.[uda_141_2852] AS [Extraction Date]
    ,T.[uda_141_2853] AS [Comments]
FROM mdm.[tbl_2_141_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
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
WHERE T.Status_ID = 1;
