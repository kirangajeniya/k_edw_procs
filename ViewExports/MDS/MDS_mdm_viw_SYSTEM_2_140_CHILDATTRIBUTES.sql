
CREATE VIEW mdm.[viw_SYSTEM_2_140_CHILDATTRIBUTES]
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
    ,T.[uda_140_2826] AS [Assured Code]
    ,T.[uda_140_2827] AS [Assured Legal Name]
    ,[Assured Client].Code AS [Assured Client]
    , T.[uda_140_2828] AS [Assured Client.ID]
    ,[Assured Client].MUID AS [Assured Client.MUID]
    ,[Assured Client].Name AS [Assured Client.Name]
    ,[Domestic Parent].Code AS [Domestic Parent]
    , T.[uda_140_2829] AS [Domestic Parent.ID]
    ,[Domestic Parent].MUID AS [Domestic Parent.MUID]
    ,[Domestic Parent].Name AS [Domestic Parent.Name]
    ,[Global Parent].Code AS [Global Parent]
    , T.[uda_140_2830] AS [Global Parent.ID]
    ,[Global Parent].MUID AS [Global Parent.MUID]
    ,[Global Parent].Name AS [Global Parent.Name]
    ,[Project Policy].Code AS [Project Policy]
    , T.[uda_140_2831] AS [Project Policy.ID]
    ,[Project Policy].MUID AS [Project Policy.MUID]
    ,[Project Policy].Name AS [Project Policy.Name]
    ,[Project Related Party].Code AS [Project Related Party]
    , T.[uda_140_2832] AS [Project Related Party.ID]
    ,[Project Related Party].MUID AS [Project Related Party.MUID]
    ,[Project Related Party].Name AS [Project Related Party.Name]
    ,T.[uda_140_2833] AS [Client Group Reporting Name]
    ,T.[uda_140_2834] AS [Start Date]
    ,T.[uda_140_2835] AS [End Date]
    ,T.[uda_140_2836] AS [Change Description]
FROM mdm.[tbl_2_140_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Assured Client]
    ON [Assured Client].ID = T.[uda_140_2828] AND [Assured Client].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Domestic Parent]
    ON [Domestic Parent].ID = T.[uda_140_2829] AND [Domestic Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Global Parent]
    ON [Global Parent].ID = T.[uda_140_2830] AND [Global Parent].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Project Policy]
    ON [Project Policy].ID = T.[uda_140_2831] AND [Project Policy].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_141_EN] AS [Project Related Party]
    ON [Project Related Party].ID = T.[uda_140_2832] AND [Project Related Party].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
