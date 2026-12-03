
CREATE VIEW mdm.[viw_SYSTEM_2_62_CHILDATTRIBUTES]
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
    ,[Year Of Account].Code AS [Year Of Account]
    , T.[uda_62_1159] AS [Year Of Account.ID]
    ,[Year Of Account].MUID AS [Year Of Account.MUID]
    ,[Year Of Account].Name AS [Year Of Account.Name]
    ,[Class Of Business].Code AS [Class Of Business]
    , T.[uda_62_1160] AS [Class Of Business.ID]
    ,[Class Of Business].MUID AS [Class Of Business.MUID]
    ,[Class Of Business].Name AS [Class Of Business.Name]
    ,[Lloyds Risk Code].Code AS [Lloyds Risk Code]
    , T.[uda_62_1161] AS [Lloyds Risk Code.ID]
    ,[Lloyds Risk Code].MUID AS [Lloyds Risk Code.MUID]
    ,[Lloyds Risk Code].Name AS [Lloyds Risk Code.Name]
    ,[Underwriter].Code AS [Underwriter]
    , T.[uda_62_1162] AS [Underwriter.ID]
    ,[Underwriter].MUID AS [Underwriter.MUID]
    ,[Underwriter].Name AS [Underwriter.Name]
    ,T.[uda_62_1163] AS [New Business Max Limit per Risk or Programme]
    ,T.[uda_62_1164] AS [Renewal Business Max Limit per Risk or Programme]
    ,T.[uda_62_1165] AS [Maximum Premium per Risk or Programme]
    ,T.[uda_62_1166] AS [Maximum Brokerage Per Cent]
    ,[Can Promise Lines].Code AS [Can Promise Lines]
    , T.[uda_62_1167] AS [Can Promise Lines.ID]
    ,[Can Promise Lines].MUID AS [Can Promise Lines.MUID]
    ,[Can Promise Lines].Name AS [Can Promise Lines.Name]
    ,[Can Endorse].Code AS [Can Endorse]
    , T.[uda_62_1168] AS [Can Endorse.ID]
    ,[Can Endorse].MUID AS [Can Endorse.MUID]
    ,[Can Endorse].Name AS [Can Endorse.Name]
    ,[Can Write Direct Business].Code AS [Can Write Direct Business]
    , T.[uda_62_1169] AS [Can Write Direct Business.ID]
    ,[Can Write Direct Business].MUID AS [Can Write Direct Business.MUID]
    ,[Can Write Direct Business].Name AS [Can Write Direct Business.Name]
    ,[Can Accept FAC RI].Code AS [Can Accept FAC RI]
    , T.[uda_62_1170] AS [Can Accept FAC RI.ID]
    ,[Can Accept FAC RI].MUID AS [Can Accept FAC RI.MUID]
    ,[Can Accept FAC RI].Name AS [Can Accept FAC RI.Name]
    ,[Can Accept Treaty Business].Code AS [Can Accept Treaty Business]
    , T.[uda_62_1171] AS [Can Accept Treaty Business.ID]
    ,[Can Accept Treaty Business].MUID AS [Can Accept Treaty Business.MUID]
    ,[Can Accept Treaty Business].Name AS [Can Accept Treaty Business.Name]
    ,[May accept prior-submit binders and lineslips].Code AS [May accept prior-submit binders and lineslips]
    , T.[uda_62_1172] AS [May accept prior-submit binders and lineslips.ID]
    ,[May accept prior-submit binders and lineslips].MUID AS [May accept prior-submit binders and lineslips.MUID]
    ,[May accept prior-submit binders and lineslips].Name AS [May accept prior-submit binders and lineslips.Name]
    ,[May accept consortia, full and rated binders].Code AS [May accept consortia, full and rated binders]
    , T.[uda_62_1173] AS [May accept consortia, full and rated binders.ID]
    ,[May accept consortia, full and rated binders].MUID AS [May accept consortia, full and rated binders.MUID]
    ,[May accept consortia, full and rated binders].Name AS [May accept consortia, full and rated binders.Name]
    ,[Can Write Master and Group Policies].Code AS [Can Write Master and Group Policies]
    , T.[uda_62_1174] AS [Can Write Master and Group Policies.ID]
    ,[Can Write Master and Group Policies].MUID AS [Can Write Master and Group Policies.MUID]
    ,[Can Write Master and Group Policies].Name AS [Can Write Master and Group Policies.Name]
    ,[Can Write Rated Binders].Code AS [Can Write Rated Binders]
    , T.[uda_62_1175] AS [Can Write Rated Binders.ID]
    ,[Can Write Rated Binders].MUID AS [Can Write Rated Binders.MUID]
    ,[Can Write Rated Binders].Name AS [Can Write Rated Binders.Name]
    ,[Can Write Limited Binders].Code AS [Can Write Limited Binders]
    , T.[uda_62_1176] AS [Can Write Limited Binders.ID]
    ,[Can Write Limited Binders].MUID AS [Can Write Limited Binders.MUID]
    ,[Can Write Limited Binders].Name AS [Can Write Limited Binders.Name]
    ,[May accept profit commissions, profit sharing or similar clauses].Code AS [May accept profit commissions, profit sharing or similar clauses]
    , T.[uda_62_1177] AS [May accept profit commissions, profit sharing or similar clauses.ID]
    ,[May accept profit commissions, profit sharing or similar clauses].MUID AS [May accept profit commissions, profit sharing or similar clauses.MUID]
    ,[May accept profit commissions, profit sharing or similar clauses].Name AS [May accept profit commissions, profit sharing or similar clauses.Name]
    ,[Can Purchase FAC RI].Code AS [Can Purchase FAC RI]
    , T.[uda_62_1178] AS [Can Purchase FAC RI.ID]
    ,[Can Purchase FAC RI].MUID AS [Can Purchase FAC RI.MUID]
    ,[Can Purchase FAC RI].Name AS [Can Purchase FAC RI.Name]
    ,[Can Purchase Treaty RI].Code AS [Can Purchase Treaty RI]
    , T.[uda_62_1179] AS [Can Purchase Treaty RI.ID]
    ,[Can Purchase Treaty RI].MUID AS [Can Purchase Treaty RI.MUID]
    ,[Can Purchase Treaty RI].Name AS [Can Purchase Treaty RI.Name]
    ,T.[uda_62_1180] AS [Max Policy Period Months inc Odd Time]
    ,[May write global programmes].Code AS [May write global programmes]
    , T.[uda_62_2476] AS [May write global programmes.ID]
    ,[May write global programmes].MUID AS [May write global programmes.MUID]
    ,[May write global programmes].Name AS [May write global programmes.Name]
    ,T.[uda_62_1181] AS [Permitted Deviation From Approved Pricing tools PC]
    ,[Can Accept DIC From Placed Reinsurances].Code AS [Can Accept DIC From Placed Reinsurances]
    , T.[uda_62_1182] AS [Can Accept DIC From Placed Reinsurances.ID]
    ,[Can Accept DIC From Placed Reinsurances].MUID AS [Can Accept DIC From Placed Reinsurances.MUID]
    ,[Can Accept DIC From Placed Reinsurances].Name AS [Can Accept DIC From Placed Reinsurances.Name]
    ,T.[uda_62_1183] AS [Max No Of Days In Advance Of Incept Date To Bind]
    ,T.[uda_62_1184] AS [Max Number of Days Post Inception To Quote]
    ,[Limit Currency].Code AS [Limit Currency]
    , T.[uda_62_1185] AS [Limit Currency.ID]
    ,[Limit Currency].MUID AS [Limit Currency.MUID]
    ,[Limit Currency].Name AS [Limit Currency.Name]
    ,[Method Of Placement].Code AS [Method Of Placement]
    , T.[uda_62_1186] AS [Method Of Placement.ID]
    ,[Method Of Placement].MUID AS [Method Of Placement.MUID]
    ,[Method Of Placement].Name AS [Method Of Placement.Name]
    ,[Office].Code AS [Office]
    , T.[uda_62_1655] AS [Office.ID]
    ,[Office].MUID AS [Office.MUID]
    ,[Office].Name AS [Office.Name]
    ,[Product Department].Code AS [Product Department]
    , T.[uda_62_1653] AS [Product Department.ID]
    ,[Product Department].MUID AS [Product Department.MUID]
    ,[Product Department].Name AS [Product Department.Name]
    ,T.[uda_62_1654] AS [Date of Departure]
    ,T.[uda_62_1814] AS [Comments]
FROM mdm.[tbl_2_62_EN] AS T
LEFT JOIN mdm.tblUser eu
    ON T.EnterUserID = eu.ID
LEFT JOIN mdm.tblUser lcu
    ON T.LastChgUserID = lcu.ID
LEFT JOIN mdm.[tbl_2_30_EN] AS [Year Of Account]
    ON [Year Of Account].ID = T.[uda_62_1159] AND [Year Of Account].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_9_EN] AS [Class Of Business]
    ON [Class Of Business].ID = T.[uda_62_1160] AND [Class Of Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_38_EN] AS [Lloyds Risk Code]
    ON [Lloyds Risk Code].ID = T.[uda_62_1161] AND [Lloyds Risk Code].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_65_EN] AS [Underwriter]
    ON [Underwriter].ID = T.[uda_62_1162] AND [Underwriter].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Promise Lines]
    ON [Can Promise Lines].ID = T.[uda_62_1167] AND [Can Promise Lines].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Endorse]
    ON [Can Endorse].ID = T.[uda_62_1168] AND [Can Endorse].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Direct Business]
    ON [Can Write Direct Business].ID = T.[uda_62_1169] AND [Can Write Direct Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept FAC RI]
    ON [Can Accept FAC RI].ID = T.[uda_62_1170] AND [Can Accept FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept Treaty Business]
    ON [Can Accept Treaty Business].ID = T.[uda_62_1171] AND [Can Accept Treaty Business].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept prior-submit binders and lineslips]
    ON [May accept prior-submit binders and lineslips].ID = T.[uda_62_1172] AND [May accept prior-submit binders and lineslips].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept consortia, full and rated binders]
    ON [May accept consortia, full and rated binders].ID = T.[uda_62_1173] AND [May accept consortia, full and rated binders].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Master and Group Policies]
    ON [Can Write Master and Group Policies].ID = T.[uda_62_1174] AND [Can Write Master and Group Policies].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Rated Binders]
    ON [Can Write Rated Binders].ID = T.[uda_62_1175] AND [Can Write Rated Binders].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Write Limited Binders]
    ON [Can Write Limited Binders].ID = T.[uda_62_1176] AND [Can Write Limited Binders].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May accept profit commissions, profit sharing or similar clauses]
    ON [May accept profit commissions, profit sharing or similar clauses].ID = T.[uda_62_1177] AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase FAC RI]
    ON [Can Purchase FAC RI].ID = T.[uda_62_1178] AND [Can Purchase FAC RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Purchase Treaty RI]
    ON [Can Purchase Treaty RI].ID = T.[uda_62_1179] AND [Can Purchase Treaty RI].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [May write global programmes]
    ON [May write global programmes].ID = T.[uda_62_2476] AND [May write global programmes].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_59_EN] AS [Can Accept DIC From Placed Reinsurances]
    ON [Can Accept DIC From Placed Reinsurances].ID = T.[uda_62_1182] AND [Can Accept DIC From Placed Reinsurances].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_12_EN] AS [Limit Currency]
    ON [Limit Currency].ID = T.[uda_62_1185] AND [Limit Currency].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_63_EN] AS [Method Of Placement]
    ON [Method Of Placement].ID = T.[uda_62_1186] AND [Method Of Placement].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_64_EN] AS [Office]
    ON [Office].ID = T.[uda_62_1655] AND [Office].Version_ID = T.Version_ID
LEFT JOIN mdm.[tbl_2_89_EN] AS [Product Department]
    ON [Product Department].ID = T.[uda_62_1653] AND [Product Department].Version_ID = T.Version_ID
WHERE T.Status_ID = 1;
