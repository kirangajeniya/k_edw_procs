
CREATE VIEW mdm.[viw_SYSTEM_2_66_CHILDATTRIBUTES]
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
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_66_1206] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_66_1207] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,[Permitted Flag].Code AS [Permitted Flag]
    , T.[uda_66_1208] AS [Permitted Flag.ID]
    ,[Permitted Flag].MUID AS [Permitted Flag.MUID]
    ,[Permitted Flag].Name AS [Permitted Flag.Name]
FROM mdm.[tbl_2_66_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_66_1206] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_66_1207] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Permitted Flag]
    ON [Permitted Flag].ID = T.[uda_66_1208] AND [Permitted Flag].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
