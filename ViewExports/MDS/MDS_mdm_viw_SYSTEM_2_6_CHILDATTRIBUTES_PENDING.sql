
CREATE VIEW mdm.[viw_SYSTEM_2_6_CHILDATTRIBUTES_PENDING]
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
    ,[Credit Rating].Code AS [Credit Rating]
    , T.[uda_6_491] AS [Credit Rating.ID]
    ,[Credit Rating].MUID AS [Credit Rating.MUID]
    ,[Credit Rating].Name AS [Credit Rating.Name]
    ,CASE WHEN T.[uda_6_491]IS NULL THEN 0 ELSE 1 END AS [Credit Rating.IsChanged]
    ,[Tail].Code AS [Tail]
    , T.[uda_6_492] AS [Tail.ID]
    ,[Tail].MUID AS [Tail.MUID]
    ,[Tail].Name AS [Tail.Name]
    ,CASE WHEN T.[uda_6_492]IS NULL THEN 0 ELSE 1 END AS [Tail.IsChanged]
            ,NULLIF(T.[uda_6_493], -98765432101234567890/* @SysNull_Number */) AS [Bad Debt Provision Percent]
            ,CASE WHEN T.[uda_6_493] IS NULL THEN 0 ELSE 1 END AS [Bad Debt Provision Percent.IsChanged]
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_6_1414] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,CASE WHEN T.[uda_6_1414]IS NULL THEN 0 ELSE 1 END AS [Jurisdiction.IsChanged]
FROM mdm.[tbl_2_6_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_6_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_10_EN] AS [Credit Rating]
    ON [Credit Rating].ID = T.[uda_6_491] AND [Credit Rating].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_26_EN] AS [Tail]
    ON [Tail].ID = T.[uda_6_492] AND [Tail].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_6_1414] AND [Jurisdiction].Version_ID = T.Version_ID
