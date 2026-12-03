
CREATE VIEW dbo.vw_Audit_Stats_Staging
AS
SELECT     TOP 100 PERCENT dbo.ICRUREP_Revenue_Code.[Premium Flag], dbo.ICRUREP_Revenue_Code.[Claim Flag], 
                      dbo.ICRUREP_Revenue_Code.[Expense Flag], dbo.ICRUREP_Revenue_Code.[Exchange Diff Flag], dbo.ICRUREP_Revenue_Code.[Reserve Flag], 
                      dbo.ZSE3_Statistics_Amount.[INCAS Amount Code], dbo.ZUMA_Policy_Master.[Master Sequence], dbo.ZSE3_Statistics_Amount.[Trn Amt - Clsd Base], 
                      dbo.ZSE5_Statistics_Posting.[Gross/RI Indicator], dbo.ZSE5_Statistics_Posting.[Accounting Period], dbo.ZUMA_Policy_Master.[Master Number], 
                      dbo.ZUMA_Policy_Master.[Master Reference], dbo.ZSE5_Statistics_Posting.[Journal Type], dbo.ZSE5_Statistics_Posting.[Allocation Status], 
                      dbo.ZSE5_Statistics_Posting.[Stats Ledger Sequence]
FROM         dbo.ZSE3_Statistics_Amount LEFT OUTER JOIN
                      dbo.ICRUREP_Revenue_Code ON 
                      dbo.ZSE3_Statistics_Amount.[INCAS Amount Code] = dbo.ICRUREP_Revenue_Code.[INCAS Amount Code] LEFT OUTER JOIN
                      dbo.ZSE5_Statistics_Posting ON dbo.ZSE5_Statistics_Posting.[GGN Stats Posting Seq] = dbo.ZSE3_Statistics_Amount.[GGN Stats Posting Seq] AND 
                      dbo.ZSE5_Statistics_Posting.[GGN Stats Header Seq] = dbo.ZSE3_Statistics_Amount.[GGN Stats Header Seq] LEFT OUTER JOIN
                      dbo.ZSE0_Statistics_Header ON 
                      dbo.ZSE0_Statistics_Header.[GGN Stats Header Seq] = dbo.ZSE5_Statistics_Posting.[GGN Stats Header Seq] LEFT OUTER JOIN
                      dbo.ZUMA_Policy_Master ON dbo.ZUMA_Policy_Master.[Master Number] = dbo.ZSE0_Statistics_Header.[Master Number] AND 
                      dbo.ZUMA_Policy_Master.[Master Sequence] = dbo.ZSE0_Statistics_Header.[Master Sequence]


