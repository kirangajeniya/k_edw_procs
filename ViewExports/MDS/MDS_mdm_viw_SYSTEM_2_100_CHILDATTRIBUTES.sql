
CREATE VIEW mdm.[viw_SYSTEM_2_100_CHILDATTRIBUTES]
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
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_100_1867] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
    ,T.[uda_100_1868] AS [Year Of Account]
    ,T.[uda_100_1869] AS [Number Of Months Not Yet Due]
FROM mdm.[tbl_2_100_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_100_1867] AND [Jurisdiction].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
