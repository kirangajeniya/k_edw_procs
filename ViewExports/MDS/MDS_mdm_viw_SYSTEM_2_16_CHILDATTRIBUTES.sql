
CREATE VIEW mdm.[viw_SYSTEM_2_16_CHILDATTRIBUTES]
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
    ,[AM Best].Code AS [AM Best]
    , T.[uda_16_1699] AS [AM Best.ID]
    ,[AM Best].MUID AS [AM Best.MUID]
    ,[AM Best].Name AS [AM Best.Name]
    ,[Participant Group].Code AS [Participant Group]
    , T.[uda_16_1700] AS [Participant Group.ID]
    ,[Participant Group].MUID AS [Participant Group.MUID]
    ,[Participant Group].Name AS [Participant Group.Name]
    ,[AM Best ICR].Code AS [AM Best ICR]
    , T.[uda_16_2326] AS [AM Best ICR.ID]
    ,[AM Best ICR].MUID AS [AM Best ICR.MUID]
    ,[AM Best ICR].Name AS [AM Best ICR.Name]
    ,[Security Group].Code AS [Security Group]
    , T.[uda_16_1701] AS [Security Group.ID]
    ,[Security Group].MUID AS [Security Group.MUID]
    ,[Security Group].Name AS [Security Group.Name]
    ,[Standard Poor].Code AS [Standard Poor]
    , T.[uda_16_1702] AS [Standard Poor.ID]
    ,[Standard Poor].MUID AS [Standard Poor.MUID]
    ,[Standard Poor].Name AS [Standard Poor.Name]
    ,[Conformed Name].Code AS [Conformed Name]
    , T.[uda_16_1703] AS [Conformed Name.ID]
    ,[Conformed Name].MUID AS [Conformed Name.MUID]
    ,[Conformed Name].Name AS [Conformed Name.Name]
    ,[Legal Name].Code AS [Legal Name]
    , T.[uda_16_1704] AS [Legal Name.ID]
    ,[Legal Name].MUID AS [Legal Name.MUID]
    ,[Legal Name].Name AS [Legal Name.Name]
    ,T.[uda_16_1816] AS [FFHID]
FROM mdm.[tbl_2_16_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [AM Best]
    ON [AM Best].ID = T.[uda_16_1699] AND [AM Best].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Participant Group]
    ON [Participant Group].ID = T.[uda_16_1700] AND [Participant Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_120_EN] AS [AM Best ICR]
    ON [AM Best ICR].ID = T.[uda_16_2326] AND [AM Best ICR].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Security Group]
    ON [Security Group].ID = T.[uda_16_1701] AND [Security Group].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_11_EN] AS [Standard Poor]
    ON [Standard Poor].ID = T.[uda_16_1702] AND [Standard Poor].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Conformed Name]
    ON [Conformed Name].ID = T.[uda_16_1703] AND [Conformed Name].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_91_EN] AS [Legal Name]
    ON [Legal Name].ID = T.[uda_16_1704] AND [Legal Name].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
