
CREATE VIEW mdm.[viw_SYSTEM_2_63_CHILDATTRIBUTES]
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
    ,[Lloyds Method of Placement].Code AS [Lloyds Method of Placement]
    , T.[uda_63_1346] AS [Lloyds Method of Placement.ID]
    ,[Lloyds Method of Placement].MUID AS [Lloyds Method of Placement.MUID]
    ,[Lloyds Method of Placement].Name AS [Lloyds Method of Placement.Name]
FROM mdm.[tbl_2_63_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_72_EN] AS [Lloyds Method of Placement]
    ON [Lloyds Method of Placement].ID = T.[uda_63_1346] AND [Lloyds Method of Placement].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
