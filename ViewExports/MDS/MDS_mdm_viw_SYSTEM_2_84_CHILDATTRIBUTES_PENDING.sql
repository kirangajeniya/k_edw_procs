
CREATE VIEW mdm.[viw_SYSTEM_2_84_CHILDATTRIBUTES_PENDING]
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
    ,[Underwriter].Code AS [Underwriter]
    , T.[uda_84_1543] AS [Underwriter.ID]
    ,[Underwriter].MUID AS [Underwriter.MUID]
    ,[Underwriter].Name AS [Underwriter.Name]
    ,CASE WHEN T.[uda_84_1543]IS NULL THEN 0 ELSE 1 END AS [Underwriter.IsChanged]
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_84_1544] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,CASE WHEN T.[uda_84_1544]IS NULL THEN 0 ELSE 1 END AS [Year Of Account.IsChanged]
    ,[Department].Code AS [Department]
    , T.[uda_84_1545] AS [Department.ID]
    ,[Department].MUID AS [Department.MUID]
    ,[Department].Name AS [Department.Name]
    ,CASE WHEN T.[uda_84_1545]IS NULL THEN 0 ELSE 1 END AS [Department.IsChanged]
    ,[Line of Business].Code AS [Line of Business]
    , T.[uda_84_1546] AS [Line of Business.ID]
    ,[Line of Business].MUID AS [Line of Business.MUID]
    ,[Line of Business].Name AS [Line of Business.Name]
    ,CASE WHEN T.[uda_84_1546]IS NULL THEN 0 ELSE 1 END AS [Line of Business.IsChanged]
    ,[Is Primary].Code AS [Is Primary]
    , T.[uda_84_1547] AS [Is Primary.ID]
    ,[Is Primary].MUID AS [Is Primary.MUID]
    ,[Is Primary].Name AS [Is Primary.Name]
    ,CASE WHEN T.[uda_84_1547]IS NULL THEN 0 ELSE 1 END AS [Is Primary.IsChanged]
    ,[Policy Limit Currency].Code AS [Policy Limit Currency]
    , T.[uda_84_1548] AS [Policy Limit Currency.ID]
    ,[Policy Limit Currency].MUID AS [Policy Limit Currency.MUID]
    ,[Policy Limit Currency].Name AS [Policy Limit Currency.Name]
    ,CASE WHEN T.[uda_84_1548]IS NULL THEN 0 ELSE 1 END AS [Policy Limit Currency.IsChanged]
            ,NULLIF(T.[uda_84_1549], -98765432101234567890/* @SysNull_Number */) AS [New Business Max Limit per Risk or Programme]
            ,CASE WHEN T.[uda_84_1549] IS NULL THEN 0 ELSE 1 END AS [New Business Max Limit per Risk or Programme.IsChanged]
            ,NULLIF(T.[uda_84_1550], -98765432101234567890/* @SysNull_Number */) AS [Renewal Business Max Limit per Risk or Programme]
            ,CASE WHEN T.[uda_84_1550] IS NULL THEN 0 ELSE 1 END AS [Renewal Business Max Limit per Risk or Programme.IsChanged]
            ,NULLIF(T.[uda_84_1551], -98765432101234567890/* @SysNull_Number */) AS [Maximum Premium per Risk or Programme]
            ,CASE WHEN T.[uda_84_1551] IS NULL THEN 0 ELSE 1 END AS [Maximum Premium per Risk or Programme.IsChanged]
            ,NULLIF(T.[uda_84_1552], -98765432101234567890/* @SysNull_Number */) AS [Maximum Brokerage Per Cent]
            ,CASE WHEN T.[uda_84_1552] IS NULL THEN 0 ELSE 1 END AS [Maximum Brokerage Per Cent.IsChanged]
    ,[Can Write Direct Business].Code AS [Can Write Direct Business]
    , T.[uda_84_1553] AS [Can Write Direct Business.ID]
    ,[Can Write Direct Business].MUID AS [Can Write Direct Business.MUID]
    ,[Can Write Direct Business].Name AS [Can Write Direct Business.Name]
    ,CASE WHEN T.[uda_84_1553]IS NULL THEN 0 ELSE 1 END AS [Can Write Direct Business.IsChanged]
    ,[Can Accept FAC RI].Code AS [Can Accept FAC RI]
    , T.[uda_84_1554] AS [Can Accept FAC RI.ID]
    ,[Can Accept FAC RI].MUID AS [Can Accept FAC RI.MUID]
    ,[Can Accept FAC RI].Name AS [Can Accept FAC RI.Name]
    ,CASE WHEN T.[uda_84_1554]IS NULL THEN 0 ELSE 1 END AS [Can Accept FAC RI.IsChanged]
    ,[Can Accept Treaty Business].Code AS [Can Accept Treaty Business]
    , T.[uda_84_1555] AS [Can Accept Treaty Business.ID]
    ,[Can Accept Treaty Business].MUID AS [Can Accept Treaty Business.MUID]
    ,[Can Accept Treaty Business].Name AS [Can Accept Treaty Business.Name]
    ,CASE WHEN T.[uda_84_1555]IS NULL THEN 0 ELSE 1 END AS [Can Accept Treaty Business.IsChanged]
    ,[Can Purchase FAC RI].Code AS [Can Purchase FAC RI]
    , T.[uda_84_1556] AS [Can Purchase FAC RI.ID]
    ,[Can Purchase FAC RI].MUID AS [Can Purchase FAC RI.MUID]
    ,[Can Purchase FAC RI].Name AS [Can Purchase FAC RI.Name]
    ,CASE WHEN T.[uda_84_1556]IS NULL THEN 0 ELSE 1 END AS [Can Purchase FAC RI.IsChanged]
    ,[Can Purchase Treaty RI].Code AS [Can Purchase Treaty RI]
    , T.[uda_84_1557] AS [Can Purchase Treaty RI.ID]
    ,[Can Purchase Treaty RI].MUID AS [Can Purchase Treaty RI.MUID]
    ,[Can Purchase Treaty RI].Name AS [Can Purchase Treaty RI.Name]
    ,CASE WHEN T.[uda_84_1557]IS NULL THEN 0 ELSE 1 END AS [Can Purchase Treaty RI.IsChanged]
    ,[May accept consortia, full and rated binders].Code AS [May accept consortia, full and rated binders]
    , T.[uda_84_2235] AS [May accept consortia, full and rated binders.ID]
    ,[May accept consortia, full and rated binders].MUID AS [May accept consortia, full and rated binders.MUID]
    ,[May accept consortia, full and rated binders].Name AS [May accept consortia, full and rated binders.Name]
    ,CASE WHEN T.[uda_84_2235]IS NULL THEN 0 ELSE 1 END AS [May accept consortia, full and rated binders.IsChanged]
    ,[May accept prior-submit binders and lineslips].Code AS [May accept prior-submit binders and lineslips]
    , T.[uda_84_2236] AS [May accept prior-submit binders and lineslips.ID]
    ,[May accept prior-submit binders and lineslips].MUID AS [May accept prior-submit binders and lineslips.MUID]
    ,[May accept prior-submit binders and lineslips].Name AS [May accept prior-submit binders and lineslips.Name]
    ,CASE WHEN T.[uda_84_2236]IS NULL THEN 0 ELSE 1 END AS [May accept prior-submit binders and lineslips.IsChanged]
    ,[May accept profit commissions, profit sharing or similar clauses].Code AS [May accept profit commissions, profit sharing or similar clauses]
    , T.[uda_84_2237] AS [May accept profit commissions, profit sharing or similar clauses.ID]
    ,[May accept profit commissions, profit sharing or similar clauses].MUID AS [May accept profit commissions, profit sharing or similar clauses.MUID]
    ,[May accept profit commissions, profit sharing or similar clauses].Name AS [May accept profit commissions, profit sharing or similar clauses.Name]
    ,CASE WHEN T.[uda_84_2237]IS NULL THEN 0 ELSE 1 END AS [May accept profit commissions, profit sharing or similar clauses.IsChanged]
            ,NULLIF(T.[uda_84_1558], -98765432101234567890/* @SysNull_Number */) AS [Max Policy Period Months inc Odd Time]
            ,CASE WHEN T.[uda_84_1558] IS NULL THEN 0 ELSE 1 END AS [Max Policy Period Months inc Odd Time.IsChanged]
    ,[May write global programmes].Code AS [May write global programmes]
    , T.[uda_84_2477] AS [May write global programmes.ID]
    ,[May write global programmes].MUID AS [May write global programmes.MUID]
    ,[May write global programmes].Name AS [May write global programmes.Name]
    ,CASE WHEN T.[uda_84_2477]IS NULL THEN 0 ELSE 1 END AS [May write global programmes.IsChanged]
            ,NULLIF(T.[uda_84_1559], -98765432101234567890/* @SysNull_Number */) AS [Permitted Deviation From Approved Pricing tools PC]
            ,CASE WHEN T.[uda_84_1559] IS NULL THEN 0 ELSE 1 END AS [Permitted Deviation From Approved Pricing tools PC.IsChanged]
            ,NULLIF(T.[uda_84_1560], -98765432101234567890/* @SysNull_Number */) AS [Max No Of Days In Advance Of Incept Date To Bind]
            ,CASE WHEN T.[uda_84_1560] IS NULL THEN 0 ELSE 1 END AS [Max No Of Days In Advance Of Incept Date To Bind.IsChanged]
            ,NULLIF(T.[uda_84_1561], -98765432101234567890/* @SysNull_Number */) AS [Max Number of Days Post Inception To Quote]
            ,CASE WHEN T.[uda_84_1561] IS NULL THEN 0 ELSE 1 END AS [Max Number of Days Post Inception To Quote.IsChanged]
    ,[Direct or Assumed].Code AS [Direct or Assumed]
    , T.[uda_84_1562] AS [Direct or Assumed.ID]
    ,[Direct or Assumed].MUID AS [Direct or Assumed.MUID]
    ,[Direct or Assumed].Name AS [Direct or Assumed.Name]
    ,CASE WHEN T.[uda_84_1562]IS NULL THEN 0 ELSE 1 END AS [Direct or Assumed.IsChanged]
            ,NULLIF(T.[uda_84_1815], NCHAR(0) /* @SysNull_Text */) AS [Comments]
            ,CASE WHEN T.[uda_84_1815] IS NULL THEN 0 ELSE 1 END AS [Comments.IsChanged]
FROM mdm.[tbl_2_84_EN_PD] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.tbl_2_84_EN AS EN
    ON T.EN_ID = EN.ID AND T.Version_ID = EN.Version_ID
LEFT JOIN mdm.[tbl_2_65_EN] AS [Underwriter]
    ON [Underwriter].ID = T.[uda_84_1543] AND [Underwriter].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_84_1544] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_48_EN] AS [Department]
    ON [Department].ID = T.[uda_84_1545] AND [Department].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_49_EN] AS [Line of Business]
    ON [Line of Business].ID = T.[uda_84_1546] AND [Line of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Is Primary]
    ON [Is Primary].ID = T.[uda_84_1547] AND [Is Primary].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Policy Limit Currency]
    ON [Policy Limit Currency].ID = T.[uda_84_1548] AND [Policy Limit Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Direct Business]
    ON [Can Write Direct Business].ID = T.[uda_84_1553] AND [Can Write Direct Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept FAC RI]
    ON [Can Accept FAC RI].ID = T.[uda_84_1554] AND [Can Accept FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept Treaty Business]
    ON [Can Accept Treaty Business].ID = T.[uda_84_1555] AND [Can Accept Treaty Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase FAC RI]
    ON [Can Purchase FAC RI].ID = T.[uda_84_1556] AND [Can Purchase FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase Treaty RI]
    ON [Can Purchase Treaty RI].ID = T.[uda_84_1557] AND [Can Purchase Treaty RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept consortia, full and rated binders]
    ON [May accept consortia, full and rated binders].ID = T.[uda_84_2235] AND [May accept consortia, full and rated binders].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept prior-submit binders and lineslips]
    ON [May accept prior-submit binders and lineslips].ID = T.[uda_84_2236] AND [May accept prior-submit binders and lineslips].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept profit commissions, profit sharing or similar clauses]
    ON [May accept profit commissions, profit sharing or similar clauses].ID = T.[uda_84_2237] AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May write global programmes]
    ON [May write global programmes].ID = T.[uda_84_2477] AND [May write global programmes].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_83_EN] AS [Direct or Assumed]
    ON [Direct or Assumed].ID = T.[uda_84_1562] AND [Direct or Assumed].Version_ID = T.Version_ID
