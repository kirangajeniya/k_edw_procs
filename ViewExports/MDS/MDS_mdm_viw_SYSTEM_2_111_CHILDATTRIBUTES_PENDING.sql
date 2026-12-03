
CREATE VIEW mdm.[viw_SYSTEM_2_111_CHILDATTRIBUTES_PENDING]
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
    ,[Active Flag].Code AS [Active Flag]
    , T.[uda_111_2142] AS [Active Flag.ID]
    ,[Active Flag].MUID AS [Active Flag.MUID]
    ,[Active Flag].Name AS [Active Flag.Name]
    ,CASE WHEN T.[uda_111_2142]IS NULL THEN 0 ELSE 1 END AS [Active Flag.IsChanged]
            ,NULLIF(T.[uda_111_2143], -98765432101234567890/* @SysNull_Number */) AS [Ceded Rate]
            ,CASE WHEN T.[uda_111_2143] IS NULL THEN 0 ELSE 1 END AS [Ceded Rate.IsChanged]
            ,NULLIF(T.[uda_111_2144], -98765432101234567890/* @SysNull_Number */) AS [Commission Rate]
            ,CASE WHEN T.[uda_111_2144] IS NULL THEN 0 ELSE 1 END AS [Commission Rate.IsChanged]
    ,[Sub Minimum by Branch Flag].Code AS [Sub Minimum by Branch Flag]
    , T.[uda_111_2145] AS [Sub Minimum by Branch Flag.ID]
    ,[Sub Minimum by Branch Flag].MUID AS [Sub Minimum by Branch Flag.MUID]
    ,[Sub Minimum by Branch Flag].Name AS [Sub Minimum by Branch Flag.Name]
    ,CASE WHEN T.[uda_111_2145]IS NULL THEN 0 ELSE 1 END AS [Sub Minimum by Branch Flag.IsChanged]
            ,NULLIF(T.[uda_111_2146], -98765432101234567890/* @SysNull_Number */) AS [Minimum Premium Ceded Europe]
            ,CASE WHEN T.[uda_111_2146] IS NULL THEN 0 ELSE 1 END AS [Minimum Premium Ceded Europe.IsChanged]
            ,NULLIF(T.[uda_111_2147], -98765432101234567890/* @SysNull_Number */) AS [Minimum Premium Ceded Asia]
            ,CASE WHEN T.[uda_111_2147] IS NULL THEN 0 ELSE 1 END AS [Minimum Premium Ceded Asia.IsChanged]
    ,[Include Manual PREMIUM System Flag].Code AS [Include Manual PREMIUM System Flag]
    , T.[uda_111_2148] AS [Include Manual PREMIUM System Flag.ID]
    ,[Include Manual PREMIUM System Flag].MUID AS [Include Manual PREMIUM System Flag.MUID]
    ,[Include Manual PREMIUM System Flag].Name AS [Include Manual PREMIUM System Flag.Name]
    ,CASE WHEN T.[uda_111_2148]IS NULL THEN 0 ELSE 1 END AS [Include Manual PREMIUM System Flag.IsChanged]
FROM mdm.[tbl_2_111_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_111_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Active Flag]
    ON [Active Flag].ID = T.[uda_111_2142] AND [Active Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Sub Minimum by Branch Flag]
    ON [Sub Minimum by Branch Flag].ID = T.[uda_111_2145] AND [Sub Minimum by Branch Flag].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Include Manual PREMIUM System Flag]
    ON [Include Manual PREMIUM System Flag].ID = T.[uda_111_2148] AND [Include Manual PREMIUM System Flag].Version_ID = T.Version_ID
