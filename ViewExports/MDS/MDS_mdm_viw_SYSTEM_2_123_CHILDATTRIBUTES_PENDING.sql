
CREATE VIEW mdm.[viw_SYSTEM_2_123_CHILDATTRIBUTES_PENDING]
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
            ,NULLIF(T.[uda_123_2396], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Name]
            ,CASE WHEN T.[uda_123_2396] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Name.IsChanged]
            ,NULLIF(T.[uda_123_2397], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_Line_1]
            ,CASE WHEN T.[uda_123_2397] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_Line_1.IsChanged]
            ,NULLIF(T.[uda_123_2398], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_Line_2]
            ,CASE WHEN T.[uda_123_2398] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_Line_2.IsChanged]
            ,NULLIF(T.[uda_123_2399], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_Line_3]
            ,CASE WHEN T.[uda_123_2399] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_Line_3.IsChanged]
            ,NULLIF(T.[uda_123_2400], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_City]
            ,CASE WHEN T.[uda_123_2400] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_City.IsChanged]
            ,NULLIF(T.[uda_123_2401], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_State]
            ,CASE WHEN T.[uda_123_2401] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_State.IsChanged]
            ,NULLIF(T.[uda_123_2402], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Address_Zip]
            ,CASE WHEN T.[uda_123_2402] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Address_Zip.IsChanged]
            ,NULLIF(T.[uda_123_2403], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Country]
            ,CASE WHEN T.[uda_123_2403] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Country.IsChanged]
            ,NULLIF(T.[uda_123_2404], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Telephone_No]
            ,CASE WHEN T.[uda_123_2404] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Telephone_No.IsChanged]
            ,NULLIF(T.[uda_123_2405], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Fax_No]
            ,CASE WHEN T.[uda_123_2405] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Fax_No.IsChanged]
            ,NULLIF(T.[uda_123_2406], NCHAR(0) /* @SysNull_Text */) AS [LegalEntity_Email]
            ,CASE WHEN T.[uda_123_2406] IS NULL THEN 0 ELSE 1 END AS [LegalEntity_Email.IsChanged]
FROM mdm.[tbl_2_123_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_123_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
