
CREATE VIEW mdm.[viw_SYSTEM_2_27_CHILDATTRIBUTES]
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
    ,T.[uda_27_639] AS [ProcessPeriod]
    ,T.[uda_27_525] AS [.]
    ,T.[uda_27_528] AS [..]
    ,T.[uda_27_527] AS [...]
    ,T.[uda_27_529] AS [Reinsurance Premium Cession Percent]
    ,T.[uda_27_526] AS [Reinsurance Acquisition Cost Cession Percent]
    ,T.[uda_27_1634] AS [Refresh EDW Extract]
    ,[Jurisdiction].Code AS [Jurisdiction]
    , T.[uda_27_1417] AS [Jurisdiction.ID]
    ,[Jurisdiction].MUID AS [Jurisdiction.MUID]
    ,[Jurisdiction].Name AS [Jurisdiction.Name]
FROM mdm.[tbl_2_27_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_69_EN] AS [Jurisdiction]
    ON [Jurisdiction].ID = T.[uda_27_1417] AND [Jurisdiction].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
