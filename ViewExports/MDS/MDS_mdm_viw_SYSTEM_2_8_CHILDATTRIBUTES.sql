
CREATE VIEW mdm.[viw_SYSTEM_2_8_CHILDATTRIBUTES]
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
    ,[Currency].Code AS [Currency]
    , T.[uda_8_497] AS [Currency.ID]
    ,[Currency].MUID AS [Currency.MUID]
    ,[Currency].Name AS [Currency.Name]
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_8_498] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,T.[uda_8_499] AS [Claim Provision Discount Factor]
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_8_496] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
FROM mdm.[tbl_2_8_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency]
    ON [Currency].ID = T.[uda_8_497] AND [Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_8_498] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_8_496] AND [Solvency Class].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
