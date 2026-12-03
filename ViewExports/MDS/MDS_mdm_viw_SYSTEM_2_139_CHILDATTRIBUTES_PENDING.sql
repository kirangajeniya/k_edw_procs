
CREATE VIEW mdm.[viw_SYSTEM_2_139_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_139_2801], NCHAR(0) /* @SysNull_Text */) AS [Assured Legal Name]
            ,CASE WHEN T.[uda_139_2801] IS NULL THEN 0 ELSE 1 END AS [Assured Legal Name.IsChanged]
    ,[Assured Client].Code AS [Assured Client]
    , T.[uda_139_2802] AS [Assured Client.ID]
    ,[Assured Client].MUID AS [Assured Client.MUID]
    ,[Assured Client].Name AS [Assured Client.Name]
    ,CASE WHEN T.[uda_139_2802]IS NULL THEN 0 ELSE 1 END AS [Assured Client.IsChanged]
    ,[Domestic Parent].Code AS [Domestic Parent]
    , T.[uda_139_2803] AS [Domestic Parent.ID]
    ,[Domestic Parent].MUID AS [Domestic Parent.MUID]
    ,[Domestic Parent].Name AS [Domestic Parent.Name]
    ,CASE WHEN T.[uda_139_2803]IS NULL THEN 0 ELSE 1 END AS [Domestic Parent.IsChanged]
    ,[Global Parent].Code AS [Global Parent]
    , T.[uda_139_2804] AS [Global Parent.ID]
    ,[Global Parent].MUID AS [Global Parent.MUID]
    ,[Global Parent].Name AS [Global Parent.Name]
    ,CASE WHEN T.[uda_139_2804]IS NULL THEN 0 ELSE 1 END AS [Global Parent.IsChanged]
    ,[Project Policy].Code AS [Project Policy]
    , T.[uda_139_2805] AS [Project Policy.ID]
    ,[Project Policy].MUID AS [Project Policy.MUID]
    ,[Project Policy].Name AS [Project Policy.Name]
    ,CASE WHEN T.[uda_139_2805]IS NULL THEN 0 ELSE 1 END AS [Project Policy.IsChanged]
    ,[Project Related Party].Code AS [Project Related Party]
    , T.[uda_139_2806] AS [Project Related Party.ID]
    ,[Project Related Party].MUID AS [Project Related Party.MUID]
    ,[Project Related Party].Name AS [Project Related Party.Name]
    ,CASE WHEN T.[uda_139_2806]IS NULL THEN 0 ELSE 1 END AS [Project Related Party.IsChanged]
            ,NULLIF(T.[uda_139_2807], NCHAR(0) /* @SysNull_Text */) AS [Client Group Reporting Name]
            ,CASE WHEN T.[uda_139_2807] IS NULL THEN 0 ELSE 1 END AS [Client Group Reporting Name.IsChanged]
    ,[Status].Code AS [Status]
    , T.[uda_139_2808] AS [Status.ID]
    ,[Status].MUID AS [Status.MUID]
    ,[Status].Name AS [Status.Name]
    ,CASE WHEN T.[uda_139_2808]IS NULL THEN 0 ELSE 1 END AS [Status.IsChanged]
    ,[Reason to Exclude].Code AS [Reason to Exclude]
    , T.[uda_139_2809] AS [Reason to Exclude.ID]
    ,[Reason to Exclude].MUID AS [Reason to Exclude.MUID]
    ,[Reason to Exclude].Name AS [Reason to Exclude.Name]
    ,CASE WHEN T.[uda_139_2809]IS NULL THEN 0 ELSE 1 END AS [Reason to Exclude.IsChanged]
            ,NULLIF(T.[uda_139_2810], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Start Date]
            ,CASE WHEN T.[uda_139_2810] IS NULL THEN 0 ELSE 1 END AS [Start Date.IsChanged]
            ,NULLIF(T.[uda_139_2811], NCHAR(0) /* @SysNull_Text */) AS [Change Description]
            ,CASE WHEN T.[uda_139_2811] IS NULL THEN 0 ELSE 1 END AS [Change Description.IsChanged]
            ,NULLIF(T.[uda_139_2812], NCHAR(0) /* @SysNull_Text */) AS [Assured Name]
            ,CASE WHEN T.[uda_139_2812] IS NULL THEN 0 ELSE 1 END AS [Assured Name.IsChanged]
            ,NULLIF(T.[uda_139_2813], NCHAR(0) /* @SysNull_Text */) AS [Assured D&B]
            ,CASE WHEN T.[uda_139_2813] IS NULL THEN 0 ELSE 1 END AS [Assured D&B.IsChanged]
            ,NULLIF(T.[uda_139_2814], NCHAR(0) /* @SysNull_Text */) AS [Assured Address Line 1]
            ,CASE WHEN T.[uda_139_2814] IS NULL THEN 0 ELSE 1 END AS [Assured Address Line 1.IsChanged]
            ,NULLIF(T.[uda_139_2815], NCHAR(0) /* @SysNull_Text */) AS [Assured Address Line 2]
            ,CASE WHEN T.[uda_139_2815] IS NULL THEN 0 ELSE 1 END AS [Assured Address Line 2.IsChanged]
            ,NULLIF(T.[uda_139_2816], NCHAR(0) /* @SysNull_Text */) AS [Assured Address Line 3]
            ,CASE WHEN T.[uda_139_2816] IS NULL THEN 0 ELSE 1 END AS [Assured Address Line 3.IsChanged]
            ,NULLIF(T.[uda_139_2817], NCHAR(0) /* @SysNull_Text */) AS [Assured Address Line 4]
            ,CASE WHEN T.[uda_139_2817] IS NULL THEN 0 ELSE 1 END AS [Assured Address Line 4.IsChanged]
            ,NULLIF(T.[uda_139_2818], NCHAR(0) /* @SysNull_Text */) AS [Assured Address Line 5]
            ,CASE WHEN T.[uda_139_2818] IS NULL THEN 0 ELSE 1 END AS [Assured Address Line 5.IsChanged]
            ,NULLIF(T.[uda_139_2819], NCHAR(0) /* @SysNull_Text */) AS [Assured Postal Code]
            ,CASE WHEN T.[uda_139_2819] IS NULL THEN 0 ELSE 1 END AS [Assured Postal Code.IsChanged]
            ,NULLIF(T.[uda_139_2820], NCHAR(0) /* @SysNull_Text */) AS [Assured State]
            ,CASE WHEN T.[uda_139_2820] IS NULL THEN 0 ELSE 1 END AS [Assured State.IsChanged]
            ,NULLIF(T.[uda_139_2821], NCHAR(0) /* @SysNull_Text */) AS [Assured Country]
            ,CASE WHEN T.[uda_139_2821] IS NULL THEN 0 ELSE 1 END AS [Assured Country.IsChanged]
            ,NULLIF(T.[uda_139_2822], NCHAR(0) /* @SysNull_Text */) AS [Assured Region]
            ,CASE WHEN T.[uda_139_2822] IS NULL THEN 0 ELSE 1 END AS [Assured Region.IsChanged]
            ,NULLIF(T.[uda_139_2823], NCHAR(0) /* @SysNull_Text */) AS [Assured Phone Number]
            ,CASE WHEN T.[uda_139_2823] IS NULL THEN 0 ELSE 1 END AS [Assured Phone Number.IsChanged]
            ,NULLIF(T.[uda_139_2824], NCHAR(0) /* @SysNull_Text */) AS [Assured NAIC Industry Code]
            ,CASE WHEN T.[uda_139_2824] IS NULL THEN 0 ELSE 1 END AS [Assured NAIC Industry Code.IsChanged]
            ,NULLIF(T.[uda_139_2825], -98765432101234567890/* @SysNull_Number */) AS [Total Premium USD]
            ,CASE WHEN T.[uda_139_2825] IS NULL THEN 0 ELSE 1 END AS [Total Premium USD.IsChanged]
FROM mdm.[tbl_2_139_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_139_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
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
