
CREATE VIEW mdm.[viw_SYSTEM_2_115_CHILDATTRIBUTES]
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
    ,[Country].Code AS [Country]
    , T.[uda_115_2231] AS [Country.ID]
    ,[Country].MUID AS [Country.MUID]
    ,[Country].Name AS [Country.Name]
    ,[Part 7 Transferring Status].Code AS [Part 7 Transferring Status]
    , T.[uda_115_2232] AS [Part 7 Transferring Status.ID]
    ,[Part 7 Transferring Status].MUID AS [Part 7 Transferring Status.MUID]
    ,[Part 7 Transferring Status].Name AS [Part 7 Transferring Status.Name]
    ,[Regulated Excluded Code].Code AS [Regulated Excluded Code]
    , T.[uda_115_2234] AS [Regulated Excluded Code.ID]
    ,[Regulated Excluded Code].MUID AS [Regulated Excluded Code.MUID]
    ,[Regulated Excluded Code].Name AS [Regulated Excluded Code.Name]
FROM mdm.[tbl_2_115_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_60_EN] AS [Country]
    ON [Country].ID = T.[uda_115_2231] AND [Country].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_116_EN] AS [Part 7 Transferring Status]
    ON [Part 7 Transferring Status].ID = T.[uda_115_2232] AND [Part 7 Transferring Status].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Regulated Excluded Code]
    ON [Regulated Excluded Code].ID = T.[uda_115_2234] AND [Regulated Excluded Code].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
