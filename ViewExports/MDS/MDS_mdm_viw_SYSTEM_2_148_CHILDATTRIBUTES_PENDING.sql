
CREATE VIEW mdm.[viw_SYSTEM_2_148_CHILDATTRIBUTES_PENDING]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.CS_ID
    ,T.ID AS PD_ID
    ,T.Status_ID
    ,T.EN_ID AS ID
    ,T.MUID
    ,T.Version_ID
    ,NULLIF(T.Code, NCHAR(0) /* @SysNull_Text */) AS [Code]
    ,CASE WHEN T.Code IS NULL THEN 0 ELSE 1 END AS [Code.IsChanged]
    ,NULLIF(T.Name, NCHAR(0) /* @SysNull_Text */) AS [Name]
    ,CASE WHEN T.Name IS NULL THEN 0 ELSE 1 END AS [Name.IsChanged]
    ,T.Revision_ID AS LastChgTS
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
            ,NULLIF(T.[uda_148_2974], -98765432101234567890/* @SysNull_Number */) AS [Quarter]
            ,CASE WHEN T.[uda_148_2974] IS NULL THEN 0 ELSE 1 END AS [Quarter.IsChanged]
    ,[Currency].Code AS [Currency]
    , T.[uda_148_2975] AS [Currency.ID]
    ,[Currency].MUID AS [Currency.MUID]
    ,[Currency].Name AS [Currency.Name]
    ,CASE WHEN T.[uda_148_2975]IS NULL THEN 0 ELSE 1 END AS [Currency.IsChanged]
            ,NULLIF(T.[uda_148_2976], -98765432101234567890/* @SysNull_Number */) AS [Period End]
            ,CASE WHEN T.[uda_148_2976] IS NULL THEN 0 ELSE 1 END AS [Period End.IsChanged]
            ,NULLIF(T.[uda_148_2977], -98765432101234567890/* @SysNull_Number */) AS [Average]
            ,CASE WHEN T.[uda_148_2977] IS NULL THEN 0 ELSE 1 END AS [Average.IsChanged]
FROM mdm.[tbl_2_148_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_148_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Currency]
    ON [Currency].ID = T.[uda_148_2975] AND [Currency].Version_ID = T.Version_ID
