
CREATE VIEW mdm.[viw_SYSTEM_3_126_CHILDATTRIBUTES]
/*WITH ENCRYPTION*/ AS
SELECT 
     T.ID
    ,T.MUID
    ,T.Version_ID
    ,T.Name AS Name
    ,T.Code AS Code
    ,T.ValidationStatus_ID
    ,T.ChangeTrackingMask
    ,T.LastChgTS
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
    ,T.[uda_126_2458] AS [Accounts]
    ,T.[uda_126_2459] AS [ReportID]
    ,T.[uda_126_2460] AS [ReportName]
    ,T.[uda_126_2461] AS [CognosReportPath]
    ,T.[uda_126_2462] AS [EDW Report Name]
    ,T.[uda_126_2463] AS [ProcessDay]
    ,T.[uda_126_2464] AS [ReportSubFolder]
    ,T.[uda_126_2465] AS [ParameterID]
    ,T.[uda_126_2466] AS [Report_ID]
    ,T.[uda_126_2467] AS [ParameterName]
    ,T.[uda_126_2468] AS [ParameterType]
    ,T.[uda_126_2469] AS [ParameterValue]
    ,T.[uda_126_2470] AS [ParameterMonthEnd]
    ,T.[uda_126_2471] AS [NewParameterValue]
FROM mdm.[tbl_3_126_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
