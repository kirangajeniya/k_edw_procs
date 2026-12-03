
CREATE VIEW mdm.[viw_SYSTEM_3_82_CHILDATTRIBUTES_HISTORY]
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
    ,T.[uda_82_1506] AS [Section Reference]
    ,T.[uda_82_1507] AS [Installment Key - Optional]
    ,[Credit Control Write Off Reason].Code AS [Credit Control Write Off Reason]
    , T.[uda_82_1508] AS [Credit Control Write Off Reason.ID]
    ,[Credit Control Write Off Reason].MUID AS [Credit Control Write Off Reason.MUID]
    ,[Credit Control Write Off Reason].Name AS [Credit Control Write Off Reason.Name]
    ,T.[uda_82_1509] AS [Comments - Optional]
    ,T.[uda_82_1633] AS [Date Written Off]
    ,T.[uda_82_2153] AS [Write Off CCY Code]
    ,T.[uda_82_2154] AS [Write Off Amount (Original)]
    ,T.[uda_82_2155] AS [Write Off Amount (USD)]
FROM mdm.[tbl_3_82_EN_HS] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_3_81_EN] AS [Credit Control Write Off Reason]
    ON [Credit Control Write Off Reason].ID = T.[uda_82_1508] AND [Credit Control Write Off Reason].Version_ID = T.Version_ID
