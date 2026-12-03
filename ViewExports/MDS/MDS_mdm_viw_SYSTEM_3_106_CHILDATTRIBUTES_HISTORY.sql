
CREATE VIEW mdm.[viw_SYSTEM_3_106_CHILDATTRIBUTES_HISTORY]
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
    ,T.[uda_106_1995] AS [QueryItem]
    ,T.[uda_106_1996] AS [Also Known As]
    ,T.[uda_106_1997] AS [Additional Comments]
    ,T.[uda_106_1998] AS [Sample Data]
FROM mdm.[tbl_3_106_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
