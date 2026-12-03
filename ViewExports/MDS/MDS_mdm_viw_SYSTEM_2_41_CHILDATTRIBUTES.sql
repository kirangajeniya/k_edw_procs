
CREATE VIEW mdm.[viw_SYSTEM_2_41_CHILDATTRIBUTES]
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
    , T.[uda_41_723] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,[Lloyds Segmental Class Flag].Code AS [Lloyds Segmental Class Flag]
    , T.[uda_41_724] AS [Lloyds Segmental Class Flag.ID]
    ,[Lloyds Segmental Class Flag].MUID AS [Lloyds Segmental Class Flag.MUID]
    ,[Lloyds Segmental Class Flag].Name AS [Lloyds Segmental Class Flag.Name]
    ,[Lloyds Segmental Class].Code AS [Lloyds Segmental Class]
    , T.[uda_41_725] AS [Lloyds Segmental Class.ID]
    ,[Lloyds Segmental Class].MUID AS [Lloyds Segmental Class.MUID]
    ,[Lloyds Segmental Class].Name AS [Lloyds Segmental Class.Name]
FROM mdm.[tbl_2_41_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_41_723] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_39_EN] AS [Lloyds Segmental Class Flag]
    ON [Lloyds Segmental Class Flag].ID = T.[uda_41_724] AND [Lloyds Segmental Class Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_40_EN] AS [Lloyds Segmental Class]
    ON [Lloyds Segmental Class].ID = T.[uda_41_725] AND [Lloyds Segmental Class].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
