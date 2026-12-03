
CREATE VIEW mdm.[viw_SYSTEM_3_113_CHILDATTRIBUTES_HISTORY]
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
    ,T.[uda_113_2172] AS [Region]
    ,T.[uda_113_2173] AS [Year]
    ,T.[uda_113_2174] AS [Quarter]
    ,T.[uda_113_2175] AS [Product Line]
    ,T.[uda_113_2176] AS [Form Date]
    ,T.[uda_113_2177] AS [Product Release Date]
    ,T.[uda_113_2178] AS [Comments]
FROM mdm.[tbl_3_113_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
