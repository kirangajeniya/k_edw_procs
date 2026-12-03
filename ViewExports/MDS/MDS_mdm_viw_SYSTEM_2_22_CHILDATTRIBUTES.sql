
CREATE VIEW mdm.[viw_SYSTEM_2_22_CHILDATTRIBUTES]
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
    ,[Localised Risk].Code AS [Localised Risk]
    , T.[uda_22_1094] AS [Localised Risk.ID]
    ,[Localised Risk].MUID AS [Localised Risk.MUID]
    ,[Localised Risk].Name AS [Localised Risk.Name]
    ,T.[uda_22_1309] AS [Eiopa Line of Business]
    ,[Solvency Line of Business].Code AS [Solvency Line of Business]
    , T.[uda_22_1721] AS [Solvency Line of Business.ID]
    ,[Solvency Line of Business].MUID AS [Solvency Line of Business.MUID]
    ,[Solvency Line of Business].Name AS [Solvency Line of Business.Name]
    ,T.[uda_22_2028] AS [EIOPA SII Line of Business Number]
    ,T.[uda_22_2029] AS [EUC L10 Coding]
FROM mdm.[tbl_2_22_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Localised Risk]
    ON [Localised Risk].ID = T.[uda_22_1094] AND [Localised Risk].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_92_EN] AS [Solvency Line of Business]
    ON [Solvency Line of Business].ID = T.[uda_22_1721] AND [Solvency Line of Business].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
