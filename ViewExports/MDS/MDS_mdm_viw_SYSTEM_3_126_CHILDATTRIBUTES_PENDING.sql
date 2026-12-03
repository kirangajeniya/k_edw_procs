
CREATE VIEW mdm.[viw_SYSTEM_3_126_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_126_2458], NCHAR(0) /* @SysNull_Text */) AS [Accounts]
            ,CASE WHEN T.[uda_126_2458] IS NULL THEN 0 ELSE 1 END AS [Accounts.IsChanged]
            ,NULLIF(T.[uda_126_2459], -98765432101234567890/* @SysNull_Number */) AS [ReportID]
            ,CASE WHEN T.[uda_126_2459] IS NULL THEN 0 ELSE 1 END AS [ReportID.IsChanged]
            ,NULLIF(T.[uda_126_2460], NCHAR(0) /* @SysNull_Text */) AS [ReportName]
            ,CASE WHEN T.[uda_126_2460] IS NULL THEN 0 ELSE 1 END AS [ReportName.IsChanged]
            ,NULLIF(T.[uda_126_2461], NCHAR(0) /* @SysNull_Text */) AS [CognosReportPath]
            ,CASE WHEN T.[uda_126_2461] IS NULL THEN 0 ELSE 1 END AS [CognosReportPath.IsChanged]
            ,NULLIF(T.[uda_126_2462], NCHAR(0) /* @SysNull_Text */) AS [EDW Report Name]
            ,CASE WHEN T.[uda_126_2462] IS NULL THEN 0 ELSE 1 END AS [EDW Report Name.IsChanged]
            ,NULLIF(T.[uda_126_2463], -98765432101234567890/* @SysNull_Number */) AS [ProcessDay]
            ,CASE WHEN T.[uda_126_2463] IS NULL THEN 0 ELSE 1 END AS [ProcessDay.IsChanged]
            ,NULLIF(T.[uda_126_2464], NCHAR(0) /* @SysNull_Text */) AS [ReportSubFolder]
            ,CASE WHEN T.[uda_126_2464] IS NULL THEN 0 ELSE 1 END AS [ReportSubFolder.IsChanged]
            ,NULLIF(T.[uda_126_2465], -98765432101234567890/* @SysNull_Number */) AS [ParameterID]
            ,CASE WHEN T.[uda_126_2465] IS NULL THEN 0 ELSE 1 END AS [ParameterID.IsChanged]
            ,NULLIF(T.[uda_126_2466], -98765432101234567890/* @SysNull_Number */) AS [Report_ID]
            ,CASE WHEN T.[uda_126_2466] IS NULL THEN 0 ELSE 1 END AS [Report_ID.IsChanged]
            ,NULLIF(T.[uda_126_2467], NCHAR(0) /* @SysNull_Text */) AS [ParameterName]
            ,CASE WHEN T.[uda_126_2467] IS NULL THEN 0 ELSE 1 END AS [ParameterName.IsChanged]
            ,NULLIF(T.[uda_126_2468], NCHAR(0) /* @SysNull_Text */) AS [ParameterType]
            ,CASE WHEN T.[uda_126_2468] IS NULL THEN 0 ELSE 1 END AS [ParameterType.IsChanged]
            ,NULLIF(T.[uda_126_2469], NCHAR(0) /* @SysNull_Text */) AS [ParameterValue]
            ,CASE WHEN T.[uda_126_2469] IS NULL THEN 0 ELSE 1 END AS [ParameterValue.IsChanged]
            ,NULLIF(T.[uda_126_2470], NCHAR(0) /* @SysNull_Text */) AS [ParameterMonthEnd]
            ,CASE WHEN T.[uda_126_2470] IS NULL THEN 0 ELSE 1 END AS [ParameterMonthEnd.IsChanged]
            ,NULLIF(T.[uda_126_2471], NCHAR(0) /* @SysNull_Text */) AS [NewParameterValue]
            ,CASE WHEN T.[uda_126_2471] IS NULL THEN 0 ELSE 1 END AS [NewParameterValue.IsChanged]
FROM mdm.[tbl_3_126_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_3_126_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
