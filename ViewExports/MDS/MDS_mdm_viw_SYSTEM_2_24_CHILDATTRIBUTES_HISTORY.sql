
CREATE VIEW mdm.[viw_SYSTEM_2_24_CHILDATTRIBUTES_HISTORY]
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
    ,[Default T9].Code AS [Default T9]
    , T.[uda_24_522] AS [Default T9.ID]
    ,[Default T9].MUID AS [Default T9.MUID]
    ,[Default T9].Name AS [Default T9.Name]
    ,T.[uda_24_523] AS [50pc ULAE Cede]
FROM mdm.[tbl_2_24_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_25_EN] AS [Default T9]
    ON [Default T9].ID = T.[uda_24_522] AND [Default T9].Version_ID = T.Version_ID
