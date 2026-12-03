
CREATE VIEW mdm.[viw_SYSTEM_2_60_CHILDATTRIBUTES]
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
    ,T.[uda_60_1068] AS [ISO Alpha-2 Code]
    ,T.[uda_60_1069] AS [ISO Alpha-3 Code]
    ,[ISO Standard].Code AS [ISO Standard]
    , T.[uda_60_1067] AS [ISO Standard.ID]
    ,[ISO Standard].MUID AS [ISO Standard.MUID]
    ,[ISO Standard].Name AS [ISO Standard.Name]
    ,T.[uda_60_1070] AS [ISO Numeric]
    ,T.[uda_60_1071] AS [ISO English Short Name]
    ,T.[uda_60_1072] AS [ISO French Short Name]
    ,[Lloyds Materiality].Code AS [Lloyds Materiality]
    , T.[uda_60_1073] AS [Lloyds Materiality.ID]
    ,[Lloyds Materiality].MUID AS [Lloyds Materiality.MUID]
    ,[Lloyds Materiality].Name AS [Lloyds Materiality.Name]
    ,T.[uda_60_1074] AS [Lloyds Country Code]
    ,[European Economic Area Member].Code AS [European Economic Area Member]
    , T.[uda_60_1075] AS [European Economic Area Member.ID]
    ,[European Economic Area Member].MUID AS [European Economic Area Member.MUID]
    ,[European Economic Area Member].Name AS [European Economic Area Member.Name]
    ,[AW Targeted].Code AS [AW Targeted]
    , T.[uda_60_1076] AS [AW Targeted.ID]
    ,[AW Targeted].MUID AS [AW Targeted.MUID]
    ,[AW Targeted].Name AS [AW Targeted.Name]
    ,[EIOPA Materiality].Code AS [EIOPA Materiality]
    , T.[uda_60_1306] AS [EIOPA Materiality.ID]
    ,[EIOPA Materiality].MUID AS [EIOPA Materiality.MUID]
    ,[EIOPA Materiality].Name AS [EIOPA Materiality.Name]
    ,[Solvency Region].Code AS [Solvency Region]
    , T.[uda_60_1307] AS [Solvency Region.ID]
    ,[Solvency Region].MUID AS [Solvency Region.MUID]
    ,[Solvency Region].Name AS [Solvency Region.Name]
    ,[AW White List].Code AS [AW White List]
    , T.[uda_60_1473] AS [AW White List.ID]
    ,[AW White List].MUID AS [AW White List.MUID]
    ,[AW White List].Name AS [AW White List.Name]
    ,T.[uda_60_1871] AS [Lloyds Solvency Country]
FROM mdm.[tbl_2_60_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [ISO Standard]
    ON [ISO Standard].ID = T.[uda_60_1067] AND [ISO Standard].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Lloyds Materiality]
    ON [Lloyds Materiality].ID = T.[uda_60_1073] AND [Lloyds Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [European Economic Area Member]
    ON [European Economic Area Member].ID = T.[uda_60_1075] AND [European Economic Area Member].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [AW Targeted]
    ON [AW Targeted].ID = T.[uda_60_1076] AND [AW Targeted].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [EIOPA Materiality]
    ON [EIOPA Materiality].ID = T.[uda_60_1306] AND [EIOPA Materiality].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_70_EN] AS [Solvency Region]
    ON [Solvency Region].ID = T.[uda_60_1307] AND [Solvency Region].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_80_EN] AS [AW White List]
    ON [AW White List].ID = T.[uda_60_1473] AND [AW White List].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
