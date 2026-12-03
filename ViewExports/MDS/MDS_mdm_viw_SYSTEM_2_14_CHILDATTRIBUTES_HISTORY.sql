
CREATE VIEW mdm.[viw_SYSTEM_2_14_CHILDATTRIBUTES_HISTORY]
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
    ,[Currency].Code AS [Currency]
    , T.[uda_14_505] AS [Currency.ID]
    ,[Currency].MUID AS [Currency.MUID]
    ,[Currency].Name AS [Currency.Name]
    ,T.[uda_14_506] AS [ULAE Percent]
    ,T.[uda_14_507] AS [Non ULAE Percent]
FROM mdm.[tbl_2_14_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency]
    ON [Currency].ID = T.[uda_14_505] AND [Currency].Version_ID = T.Version_ID
