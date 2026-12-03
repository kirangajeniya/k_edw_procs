
CREATE VIEW mdm.[viw_SYSTEM_2_146_CHILDATTRIBUTES]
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
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_146_2972] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,[Actuarial LOB].Code AS [Actuarial LOB]
    , T.[uda_146_2973] AS [Actuarial LOB.ID]
    ,[Actuarial LOB].MUID AS [Actuarial LOB.MUID]
    ,[Actuarial LOB].Name AS [Actuarial LOB.Name]
FROM mdm.[tbl_2_146_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_146_2972] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_145_EN] AS [Actuarial LOB]
    ON [Actuarial LOB].ID = T.[uda_146_2973] AND [Actuarial LOB].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
