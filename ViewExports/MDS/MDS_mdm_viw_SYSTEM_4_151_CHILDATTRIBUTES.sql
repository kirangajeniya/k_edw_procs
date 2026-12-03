
CREATE VIEW mdm.[viw_SYSTEM_4_151_CHILDATTRIBUTES]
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
    ,[State].Code AS [State]
    , T.[uda_151_3043] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,T.[uda_151_3044] AS [State_Filing_Sequence]
    ,T.[uda_151_3045] AS [Filing_ID_Name]
    ,T.[uda_151_3046] AS [Effective_Date]
    ,T.[uda_151_3047] AS [Expire_Date]
    ,T.[uda_151_3048] AS [ntm]
FROM mdm.[tbl_4_151_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_4_150_EN] AS [State]
    ON [State].ID = T.[uda_151_3043] AND [State].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
