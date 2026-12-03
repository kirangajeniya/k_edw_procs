
CREATE VIEW mdm.[viw_SYSTEM_2_139_CHILDATTRIBUTES]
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
    ,T.[uda_139_2801] AS [Assured Legal Name]
    ,[Assured Client].Code AS [Assured Client]
    , T.[uda_139_2802] AS [Assured Client.ID]
    ,[Assured Client].MUID AS [Assured Client.MUID]
    ,[Assured Client].Name AS [Assured Client.Name]
    ,[Domestic Parent].Code AS [Domestic Parent]
    , T.[uda_139_2803] AS [Domestic Parent.ID]
    ,[Domestic Parent].MUID AS [Domestic Parent.MUID]
    ,[Domestic Parent].Name AS [Domestic Parent.Name]
    ,[Global Parent].Code AS [Global Parent]
    , T.[uda_139_2804] AS [Global Parent.ID]
    ,[Global Parent].MUID AS [Global Parent.MUID]
    ,[Global Parent].Name AS [Global Parent.Name]
    ,[Project Policy].Code AS [Project Policy]
    , T.[uda_139_2805] AS [Project Policy.ID]
    ,[Project Policy].MUID AS [Project Policy.MUID]
    ,[Project Policy].Name AS [Project Policy.Name]
    ,[Project Related Party].Code AS [Project Related Party]
    , T.[uda_139_2806] AS [Project Related Party.ID]
    ,[Project Related Party].MUID AS [Project Related Party.MUID]
    ,[Project Related Party].Name AS [Project Related Party.Name]
    ,T.[uda_139_2807] AS [Client Group Reporting Name]
    ,[Status].Code AS [Status]
    , T.[uda_139_2808] AS [Status.ID]
    ,[Status].MUID AS [Status.MUID]
    ,[Status].Name AS [Status.Name]
    ,[Reason to Exclude].Code AS [Reason to Exclude]
    , T.[uda_139_2809] AS [Reason to Exclude.ID]
    ,[Reason to Exclude].MUID AS [Reason to Exclude.MUID]
    ,[Reason to Exclude].Name AS [Reason to Exclude.Name]
    ,T.[uda_139_2810] AS [Start Date]
    ,T.[uda_139_2811] AS [Change Description]
    ,T.[uda_139_2812] AS [Assured Name]
    ,T.[uda_139_2813] AS [Assured D&B]
    ,T.[uda_139_2814] AS [Assured Address Line 1]
    ,T.[uda_139_2815] AS [Assured Address Line 2]
    ,T.[uda_139_2816] AS [Assured Address Line 3]
    ,T.[uda_139_2817] AS [Assured Address Line 4]
    ,T.[uda_139_2818] AS [Assured Address Line 5]
    ,T.[uda_139_2819] AS [Assured Postal Code]
    ,T.[uda_139_2820] AS [Assured State]
    ,T.[uda_139_2821] AS [Assured Country]
    ,T.[uda_139_2822] AS [Assured Region]
    ,T.[uda_139_2823] AS [Assured Phone Number]
    ,T.[uda_139_2824] AS [Assured NAIC Industry Code]
    ,T.[uda_139_2825] AS [Total Premium USD]
FROM mdm.[tbl_2_139_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Assured Client]
    ON [Assured Client].ID = T.[uda_139_2802] AND [Assured Client].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Domestic Parent]
    ON [Domestic Parent].ID = T.[uda_139_2803] AND [Domestic Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Global Parent]
    ON [Global Parent].ID = T.[uda_139_2804] AND [Global Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Project Policy]
    ON [Project Policy].ID = T.[uda_139_2805] AND [Project Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Project Related Party]
    ON [Project Related Party].ID = T.[uda_139_2806] AND [Project Related Party].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_143_EN] AS [Status]
    ON [Status].ID = T.[uda_139_2808] AND [Status].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_135_EN] AS [Reason to Exclude]
    ON [Reason to Exclude].ID = T.[uda_139_2809] AND [Reason to Exclude].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
