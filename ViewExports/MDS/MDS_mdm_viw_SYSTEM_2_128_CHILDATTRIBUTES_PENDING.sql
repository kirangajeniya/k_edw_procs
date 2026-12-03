
CREATE VIEW mdm.[viw_SYSTEM_2_128_CHILDATTRIBUTES_PENDING]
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
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_128_2494] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,CASE WHEN T.[uda_128_2494]IS NULL THEN 0 ELSE 1 END AS [Jurisdiction.IsChanged]
            ,NULLIF(T.[uda_128_2496], NCHAR(0) /* @SysNull_Text */) AS [L01]
            ,CASE WHEN T.[uda_128_2496] IS NULL THEN 0 ELSE 1 END AS [L01.IsChanged]
            ,NULLIF(T.[uda_128_2495], -98765432101234567890/* @SysNull_Number */) AS [Non ULAE Provision]
            ,CASE WHEN T.[uda_128_2495] IS NULL THEN 0 ELSE 1 END AS [Non ULAE Provision.IsChanged]
            ,NULLIF(T.[uda_128_2497], -98765432101234567890/* @SysNull_Number */) AS [Non ULAE Provision Claim Split]
            ,CASE WHEN T.[uda_128_2497] IS NULL THEN 0 ELSE 1 END AS [Non ULAE Provision Claim Split.IsChanged]
            ,NULLIF(T.[uda_128_2498], -98765432101234567890/* @SysNull_Number */) AS [Non ULAE Provision Premium Split]
            ,CASE WHEN T.[uda_128_2498] IS NULL THEN 0 ELSE 1 END AS [Non ULAE Provision Premium Split.IsChanged]
FROM mdm.[tbl_2_128_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_128_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_128_2494] AND [Jurisdiction].Version_ID = T.Version_ID
