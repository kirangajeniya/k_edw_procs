
CREATE VIEW mdm.[viw_SYSTEM_4_151_CHILDATTRIBUTES_PENDING]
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
    ,[State].Code AS [State]
    , T.[uda_151_3043] AS [State.ID]
    ,[State].MUID AS [State.MUID]
    ,[State].Name AS [State.Name]
    ,CASE WHEN T.[uda_151_3043]IS NULL THEN 0 ELSE 1 END AS [State.IsChanged]
            ,NULLIF(T.[uda_151_3044], -98765432101234567890/* @SysNull_Number */) AS [State_Filing_Sequence]
            ,CASE WHEN T.[uda_151_3044] IS NULL THEN 0 ELSE 1 END AS [State_Filing_Sequence.IsChanged]
            ,NULLIF(T.[uda_151_3045], NCHAR(0) /* @SysNull_Text */) AS [Filing_ID_Name]
            ,CASE WHEN T.[uda_151_3045] IS NULL THEN 0 ELSE 1 END AS [Filing_ID_Name.IsChanged]
            ,NULLIF(T.[uda_151_3046], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Effective_Date]
            ,CASE WHEN T.[uda_151_3046] IS NULL THEN 0 ELSE 1 END AS [Effective_Date.IsChanged]
            ,NULLIF(T.[uda_151_3047], N'5555-11-22T12:34:56' /* @SysNull_DateTime */) AS [Expire_Date]
            ,CASE WHEN T.[uda_151_3047] IS NULL THEN 0 ELSE 1 END AS [Expire_Date.IsChanged]
            ,NULLIF(T.[uda_151_3048], NCHAR(0) /* @SysNull_Text */) AS [ntm]
            ,CASE WHEN T.[uda_151_3048] IS NULL THEN 0 ELSE 1 END AS [ntm.IsChanged]
FROM mdm.[tbl_4_151_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_4_151_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_4_150_EN] AS [State]
    ON [State].ID = T.[uda_151_3043] AND [State].Version_ID = T.Version_ID
