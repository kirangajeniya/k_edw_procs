
CREATE VIEW mdm.[viw_SYSTEM_2_27_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_27_639], -98765432101234567890/* @SysNull_Number */) AS [ProcessPeriod]
            ,CASE WHEN T.[uda_27_639] IS NULL THEN 0 ELSE 1 END AS [ProcessPeriod.IsChanged]
            ,NULLIF(T.[uda_27_525], -98765432101234567890/* @SysNull_Number */) AS [.]
            ,CASE WHEN T.[uda_27_525] IS NULL THEN 0 ELSE 1 END AS [..IsChanged]
            ,NULLIF(T.[uda_27_528], -98765432101234567890/* @SysNull_Number */) AS [..]
            ,CASE WHEN T.[uda_27_528] IS NULL THEN 0 ELSE 1 END AS [...IsChanged]
            ,NULLIF(T.[uda_27_527], -98765432101234567890/* @SysNull_Number */) AS [...]
            ,CASE WHEN T.[uda_27_527] IS NULL THEN 0 ELSE 1 END AS [....IsChanged]
            ,NULLIF(T.[uda_27_529], -98765432101234567890/* @SysNull_Number */) AS [Reinsurance Premium Cession Percent]
            ,CASE WHEN T.[uda_27_529] IS NULL THEN 0 ELSE 1 END AS [Reinsurance Premium Cession Percent.IsChanged]
            ,NULLIF(T.[uda_27_526], -98765432101234567890/* @SysNull_Number */) AS [Reinsurance Acquisition Cost Cession Percent]
            ,CASE WHEN T.[uda_27_526] IS NULL THEN 0 ELSE 1 END AS [Reinsurance Acquisition Cost Cession Percent.IsChanged]
            ,NULLIF(T.[uda_27_1634], NCHAR(0) /* @SysNull_Text */) AS [Refresh EDW Extract]
            ,CASE WHEN T.[uda_27_1634] IS NULL THEN 0 ELSE 1 END AS [Refresh EDW Extract.IsChanged]
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_27_1417] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,CASE WHEN T.[uda_27_1417]IS NULL THEN 0 ELSE 1 END AS [Jurisdiction.IsChanged]
FROM mdm.[tbl_2_27_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_27_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_27_1417] AND [Jurisdiction].Version_ID = T.Version_ID
