
CREATE VIEW mdm.[viw_SYSTEM_2_73_CHILDATTRIBUTES]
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
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_73_1343] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,[Lloyds Method of Placement].Code AS [Lloyds Method of Placement]
    , T.[uda_73_1344] AS [Lloyds Method of Placement.ID]
    ,[Lloyds Method of Placement].MUID AS [Lloyds Method of Placement.MUID]
    ,[Lloyds Method of Placement].Name AS [Lloyds Method of Placement.Name]
    ,[Solvency Class].Code AS [Solvency Class]
    , T.[uda_73_1345] AS [Solvency Class.ID]
    ,[Solvency Class].MUID AS [Solvency Class.MUID]
    ,[Solvency Class].Name AS [Solvency Class.Name]
FROM mdm.[tbl_2_73_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_73_1343] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_72_EN] AS [Lloyds Method of Placement]
    ON [Lloyds Method of Placement].ID = T.[uda_73_1344] AND [Lloyds Method of Placement].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_22_EN] AS [Solvency Class]
    ON [Solvency Class].ID = T.[uda_73_1345] AND [Solvency Class].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
