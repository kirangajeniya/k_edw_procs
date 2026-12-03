
CREATE VIEW mdm.[viw_SYSTEM_2_19_CHILDATTRIBUTES]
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
    ,T.[uda_19_516] AS [Gross Prudence Margin In Reserves]
    ,T.[uda_19_517] AS [Net Prudence Margin In Reserves]
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_19_515] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
FROM mdm.[tbl_2_19_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_19_515] AND [Year Of Account].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
