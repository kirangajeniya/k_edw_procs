
CREATE VIEW mdm.[viw_SYSTEM_2_119_CHILDATTRIBUTES]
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
    ,T.[uda_119_2292] AS [UMR]
    ,T.[uda_119_2293] AS [OrigSgngDate]
    ,T.[uda_119_2294] AS [OrigSgngNmbr]
    ,T.[uda_119_2295] AS [TransStatus]
    ,T.[uda_119_2296] AS [InsuranceType]
    ,T.[uda_119_2297] AS [RiskCtryCode]
    ,T.[uda_119_2298] AS [InsdDomCtryCode]
    ,T.[uda_119_2299] AS [BrkrName]
    ,T.[uda_119_2300] AS [FILCode]
    ,T.[uda_119_2301] AS [BRKRPOLREF]
    ,T.[uda_119_2302] AS [CarrierRef]
    ,T.[uda_119_2303] AS [MethodOfPlacement]
    ,T.[uda_119_2304] AS [CoverholderName]
    ,T.[uda_119_2305] AS [CoverholderPIN]
    ,T.[uda_119_2306] AS [SvcCoInd]
    ,T.[uda_119_2307] AS [DataSource]
    ,T.[uda_119_2308] AS [LeadFollow]
    ,T.[uda_119_2309] AS [OrigSynd]
FROM mdm.[tbl_2_119_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
WHERE T.Status_ID = 1;
