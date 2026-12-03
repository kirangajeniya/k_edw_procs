
CREATE VIEW mdm.[viw_SYSTEM_2_28_CHILDATTRIBUTES]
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
    ,[Distribution Channel].Code AS [Distribution Channel]
    , T.[uda_28_530] AS [Distribution Channel.ID]
    ,[Distribution Channel].MUID AS [Distribution Channel.MUID]
    ,[Distribution Channel].Name AS [Distribution Channel.Name]
    ,[Class of Business].Code AS [Class of Business]
    , T.[uda_28_531] AS [Class of Business.ID]
    ,[Class of Business].MUID AS [Class of Business.MUID]
    ,[Class of Business].Name AS [Class of Business.Name]
    ,[T2 Line of Business].Code AS [T2 Line of Business]
    , T.[uda_28_532] AS [T2 Line of Business.ID]
    ,[T2 Line of Business].MUID AS [T2 Line of Business.MUID]
    ,[T2 Line of Business].Name AS [T2 Line of Business.Name]
    ,[Year of Account].Code AS [Year of Account]
    , T.[uda_28_533] AS [Year of Account.ID]
    ,[Year of Account].MUID AS [Year of Account.MUID]
    ,[Year of Account].Name AS [Year of Account.Name]
    ,T.[uda_28_535] AS [Gross Ultimate Loss Ratio]
    ,T.[uda_28_536] AS [ULAE Percent]
    ,T.[uda_28_534] AS [Paid ULAE Percent]
FROM mdm.[tbl_2_28_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_13_EN] AS [Distribution Channel]
    ON [Distribution Channel].ID = T.[uda_28_530] AND [Distribution Channel].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class of Business]
    ON [Class of Business].ID = T.[uda_28_531] AND [Class of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_24_EN] AS [T2 Line of Business]
    ON [T2 Line of Business].ID = T.[uda_28_532] AND [T2 Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year of Account]
    ON [Year of Account].ID = T.[uda_28_533] AND [Year of Account].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
