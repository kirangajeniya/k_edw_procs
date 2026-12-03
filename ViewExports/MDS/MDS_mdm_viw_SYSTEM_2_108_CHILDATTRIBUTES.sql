
CREATE VIEW mdm.[viw_SYSTEM_2_108_CHILDATTRIBUTES]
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
    ,T.[uda_108_2025] AS [Line Of Business]
    ,T.[uda_108_2026] AS [Year Of Account]
    ,[Class Of Business].Code AS [Class Of Business]
    , T.[uda_108_2027] AS [Class Of Business.ID]
    ,[Class Of Business].MUID AS [Class Of Business.MUID]
    ,[Class Of Business].Name AS [Class Of Business.Name]
FROM mdm.[tbl_2_108_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class Of Business]
    ON [Class Of Business].ID = T.[uda_108_2027] AND [Class Of Business].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
