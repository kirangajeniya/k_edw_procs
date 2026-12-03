
CREATE VIEW mdm.[viw_SYSTEM_2_110_CHILDATTRIBUTES_HISTORY]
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
    ,T.[uda_110_2107] AS [Email Type]
    ,T.[uda_110_2108] AS [Broker Phone]
    ,[Broker Code].Code AS [Broker Code]
    , T.[uda_110_2109] AS [Broker Code.ID]
    ,[Broker Code].MUID AS [Broker Code.MUID]
    ,[Broker Code].Name AS [Broker Code.Name]
FROM mdm.[tbl_2_110_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_31_EN] AS [Broker Code]
    ON [Broker Code].ID = T.[uda_110_2109] AND [Broker Code].Version_ID = T.Version_ID
