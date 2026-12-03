
CREATE VIEW mdm.[viw_SYSTEM_2_100_CHILDATTRIBUTES_PENDING]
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
    , T.[uda_100_1867] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,CASE WHEN T.[uda_100_1867]IS NULL THEN 0 ELSE 1 END AS [Jurisdiction.IsChanged]
            ,NULLIF(T.[uda_100_1868], -98765432101234567890/* @SysNull_Number */) AS [Year Of Account]
            ,CASE WHEN T.[uda_100_1868] IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
            ,NULLIF(T.[uda_100_1869], NCHAR(0) /* @SysNull_Text */) AS [Number Of Months Not Yet Due]
            ,CASE WHEN T.[uda_100_1869] IS NULL THEN 0 ELSE 1 END AS [Number Of Months Not Yet Due.IsChanged]
FROM mdm.[tbl_2_100_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_100_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_100_1867] AND [Jurisdiction].Version_ID = T.Version_ID
