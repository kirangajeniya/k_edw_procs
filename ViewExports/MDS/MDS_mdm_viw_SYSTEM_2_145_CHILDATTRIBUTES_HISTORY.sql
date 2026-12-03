
CREATE VIEW mdm.[viw_SYSTEM_2_145_CHILDATTRIBUTES_HISTORY]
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
    ,[Lloyds Line Of Business].Code AS [Lloyds Line Of Business]
    , T.[uda_145_2971] AS [Lloyds Line Of Business.ID]
    ,[Lloyds Line Of Business].MUID AS [Lloyds Line Of Business.MUID]
    ,[Lloyds Line Of Business].Name AS [Lloyds Line Of Business.Name]
FROM mdm.[tbl_2_145_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_147_EN] AS [Lloyds Line Of Business]
    ON [Lloyds Line Of Business].ID = T.[uda_145_2971] AND [Lloyds Line Of Business].Version_ID = T.Version_ID
