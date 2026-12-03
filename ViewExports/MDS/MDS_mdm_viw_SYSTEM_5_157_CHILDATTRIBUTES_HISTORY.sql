
CREATE VIEW mdm.[viw_SYSTEM_5_157_CHILDATTRIBUTES_HISTORY]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID AS HS_ID
    ,T.Status_ID
    ,T.EN_ID AS ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ID AS LastChgTS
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
    ,[StateFiling].Code AS [StateFiling]
    , T.[uda_157_3208] AS [StateFiling.ID]
    ,[StateFiling].MUID AS [StateFiling.MUID]
    ,[StateFiling].Name AS [StateFiling.Name]
    ,[Class].Code AS [Class]
    , T.[uda_157_3209] AS [Class.ID]
    ,[Class].MUID AS [Class.MUID]
    ,[Class].Name AS [Class.Name]
    ,T.[uda_157_3210] AS [LossCost]
FROM mdm.[tbl_5_157_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_5_159_EN] AS [StateFiling]
    ON [StateFiling].ID = T.[uda_157_3208] AND [StateFiling].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_5_152_EN] AS [Class]
    ON [Class].ID = T.[uda_157_3209] AND [Class].Version_ID = T.Version_ID
