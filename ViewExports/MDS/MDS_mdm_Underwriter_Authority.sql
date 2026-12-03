CREATE VIEW mdm.[Underwriter_Authority]
/*WITH ENCRYPTION*/
AS SELECT 
     T.ID AS ID
    ,T.MUID AS MUID 
    ,V.Name AS VersionName
    ,V.Display_ID AS VersionNumber
    ,V.ID AS Version_ID
    ,DV.Name AS VersionFlag
    ,T.[Name] AS [Name]
    ,T.[Code] AS [Code]
    ,T.[ChangeTrackingMask] AS [ChangeTrackingMask]
    ,[Underwriter].Code AS [Underwriter_Code]
    ,[Underwriter].Name AS [Underwriter_Name]
    ,T.[uda_84_1543] AS [Underwriter_ID]
    ,[Year Of Account].Code AS [Year Of Account_Code]
    ,[Year Of Account].Name AS [Year Of Account_Name]
    ,T.[uda_84_1544] AS [Year Of Account_ID]
    ,[Department].Code AS [Department_Code]
    ,[Department].Name AS [Department_Name]
    ,T.[uda_84_1545] AS [Department_ID]
    ,[Line of Business].Code AS [Line of Business_Code]
    ,[Line of Business].Name AS [Line of Business_Name]
    ,T.[uda_84_1546] AS [Line of Business_ID]
    ,[Is Primary].Code AS [Is Primary_Code]
    ,[Is Primary].Name AS [Is Primary_Name]
    ,T.[uda_84_1547] AS [Is Primary_ID]
    ,[Policy Limit Currency].Code AS [Policy Limit Currency_Code]
    ,[Policy Limit Currency].Name AS [Policy Limit Currency_Name]
    ,T.[uda_84_1548] AS [Policy Limit Currency_ID]
    ,T.[uda_84_1549] AS [New Business Max Limit per Risk or Programme]
    ,T.[uda_84_1550] AS [Renewal Business Max Limit per Risk or Programme]
    ,T.[uda_84_1551] AS [Maximum Premium per Risk or Programme]
    ,T.[uda_84_1552] AS [Maximum Brokerage Per Cent]
    ,[Can Write Direct Business].Code AS [Can Write Direct Business_Code]
    ,[Can Write Direct Business].Name AS [Can Write Direct Business_Name]
    ,T.[uda_84_1553] AS [Can Write Direct Business_ID]
    ,[Can Accept FAC RI].Code AS [Can Accept FAC RI_Code]
    ,[Can Accept FAC RI].Name AS [Can Accept FAC RI_Name]
    ,T.[uda_84_1554] AS [Can Accept FAC RI_ID]
    ,[Can Accept Treaty Business].Code AS [Can Accept Treaty Business_Code]
    ,[Can Accept Treaty Business].Name AS [Can Accept Treaty Business_Name]
    ,T.[uda_84_1555] AS [Can Accept Treaty Business_ID]
    ,[Can Purchase FAC RI].Code AS [Can Purchase FAC RI_Code]
    ,[Can Purchase FAC RI].Name AS [Can Purchase FAC RI_Name]
    ,T.[uda_84_1556] AS [Can Purchase FAC RI_ID]
    ,[Can Purchase Treaty RI].Code AS [Can Purchase Treaty RI_Code]
    ,[Can Purchase Treaty RI].Name AS [Can Purchase Treaty RI_Name]
    ,T.[uda_84_1557] AS [Can Purchase Treaty RI_ID]
    ,[May accept consortia, full and rated binders].Code AS [May accept consortia, full and rated binders_Code]
    ,[May accept consortia, full and rated binders].Name AS [May accept consortia, full and rated binders_Name]
    ,T.[uda_84_2235] AS [May accept consortia, full and rated binders_ID]
    ,[May accept prior-submit binders and lineslips].Code AS [May accept prior-submit binders and lineslips_Code]
    ,[May accept prior-submit binders and lineslips].Name AS [May accept prior-submit binders and lineslips_Name]
    ,T.[uda_84_2236] AS [May accept prior-submit binders and lineslips_ID]
    ,[May accept profit commissions, profit sharing or similar clauses].Code AS [May accept profit commissions, profit sharing or similar clauses_Code]
    ,[May accept profit commissions, profit sharing or similar clauses].Name AS [May accept profit commissions, profit sharing or similar clauses_Name]
    ,T.[uda_84_2237] AS [May accept profit commissions, profit sharing or similar clauses_ID]
    ,T.[uda_84_1558] AS [Max Policy Period Months inc Odd Time]
    ,[May write global programmes].Code AS [May write global programmes_Code]
    ,[May write global programmes].Name AS [May write global programmes_Name]
    ,T.[uda_84_2477] AS [May write global programmes_ID]
    ,T.[uda_84_1559] AS [Permitted Deviation From Approved Pricing tools PC]
    ,T.[uda_84_1560] AS [Max No Of Days In Advance Of Incept Date To Bind]
    ,T.[uda_84_1561] AS [Max Number of Days Post Inception To Quote]
    ,[Direct or Assumed].Code AS [Direct or Assumed_Code]
    ,[Direct or Assumed].Name AS [Direct or Assumed_Name]
    ,T.[uda_84_1562] AS [Direct or Assumed_ID]
    ,T.[uda_84_1815] AS [Comments]
    ,T.EnterDTM AS EnterDateTime
    ,UE.UserName AS EnterUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.EnterVersionID) AS EnterVersionNumber
    ,T.LastChgDTM AS LastChgDateTime
    ,UC.UserName AS LastChgUserName
    ,(SELECT Display_ID FROM mdm.tblModelVersion WHERE ID = T.LastChgVersionID) AS LastChgVersionNumber
    ,LV.ListOption AS ValidationStatus
FROM mdm.[tbl_2_84_EN] AS T
INNER JOIN mdm.tblModelVersion AS V ON V.ID = T.Version_ID 
LEFT JOIN mdm.[tbl_2_65_EN] AS [Underwriter] ON [Underwriter].ID = T.[uda_84_1543]
    AND [Underwriter].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account] ON [Year Of Account].ID = T.[uda_84_1544]
    AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department] ON [Department].ID = T.[uda_84_1545]
    AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business] ON [Line of Business].ID = T.[uda_84_1546]
    AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Is Primary] ON [Is Primary].ID = T.[uda_84_1547]
    AND [Is Primary].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Policy Limit Currency] ON [Policy Limit Currency].ID = T.[uda_84_1548]
    AND [Policy Limit Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Direct Business] ON [Can Write Direct Business].ID = T.[uda_84_1553]
    AND [Can Write Direct Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept FAC RI] ON [Can Accept FAC RI].ID = T.[uda_84_1554]
    AND [Can Accept FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept Treaty Business] ON [Can Accept Treaty Business].ID = T.[uda_84_1555]
    AND [Can Accept Treaty Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase FAC RI] ON [Can Purchase FAC RI].ID = T.[uda_84_1556]
    AND [Can Purchase FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase Treaty RI] ON [Can Purchase Treaty RI].ID = T.[uda_84_1557]
    AND [Can Purchase Treaty RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept consortia, full and rated binders] ON [May accept consortia, full and rated binders].ID = T.[uda_84_2235]
    AND [May accept consortia, full and rated binders].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept prior-submit binders and lineslips] ON [May accept prior-submit binders and lineslips].ID = T.[uda_84_2236]
    AND [May accept prior-submit binders and lineslips].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept profit commissions, profit sharing or similar clauses] ON [May accept profit commissions, profit sharing or similar clauses].ID = T.[uda_84_2237]
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May write global programmes] ON [May write global programmes].ID = T.[uda_84_2477]
    AND [May write global programmes].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_83_EN] AS [Direct or Assumed] ON [Direct or Assumed].ID = T.[uda_84_1562]
    AND [Direct or Assumed].Version_ID = T.Version_ID
LEFT JOIN mdm.tblUser UE ON T.EnterUserID = UE.ID
LEFT JOIN mdm.tblUser UC ON T.LastChgUserID = UC.ID 
LEFT JOIN mdm.tblList LV ON LV.OptionID = T.ValidationStatus_ID AND LV.ListCode = 'lstValidationStatus' 
LEFT JOIN mdm.tblModelVersionFlag AS DV ON DV.ID =  V.VersionFlag_ID
WHERE V.VersionFlag_ID = 2
    AND T.Status_ID = 1;
