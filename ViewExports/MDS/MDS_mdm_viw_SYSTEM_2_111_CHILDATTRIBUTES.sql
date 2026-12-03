
CREATE VIEW mdm.[viw_SYSTEM_2_111_CHILDATTRIBUTES]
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
    ,[Active Flag].Code AS [Active Flag]
    , T.[uda_111_2142] AS [Active Flag.ID]
    ,[Active Flag].MUID AS [Active Flag.MUID]
    ,[Active Flag].Name AS [Active Flag.Name]
    ,T.[uda_111_2143] AS [Ceded Rate]
    ,T.[uda_111_2144] AS [Commission Rate]
    ,[Sub Minimum by Branch Flag].Code AS [Sub Minimum by Branch Flag]
    , T.[uda_111_2145] AS [Sub Minimum by Branch Flag.ID]
    ,[Sub Minimum by Branch Flag].MUID AS [Sub Minimum by Branch Flag.MUID]
    ,[Sub Minimum by Branch Flag].Name AS [Sub Minimum by Branch Flag.Name]
    ,T.[uda_111_2146] AS [Minimum Premium Ceded Europe]
    ,T.[uda_111_2147] AS [Minimum Premium Ceded Asia]
    ,[Include Manual PREMIUM System Flag].Code AS [Include Manual PREMIUM System Flag]
    , T.[uda_111_2148] AS [Include Manual PREMIUM System Flag.ID]
    ,[Include Manual PREMIUM System Flag].MUID AS [Include Manual PREMIUM System Flag.MUID]
    ,[Include Manual PREMIUM System Flag].Name AS [Include Manual PREMIUM System Flag.Name]
FROM mdm.[tbl_2_111_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Active Flag]
    ON [Active Flag].ID = T.[uda_111_2142] AND [Active Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Sub Minimum by Branch Flag]
    ON [Sub Minimum by Branch Flag].ID = T.[uda_111_2145] AND [Sub Minimum by Branch Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Include Manual PREMIUM System Flag]
    ON [Include Manual PREMIUM System Flag].ID = T.[uda_111_2148] AND [Include Manual PREMIUM System Flag].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
