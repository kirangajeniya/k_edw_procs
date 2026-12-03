
CREATE  VIEW dbo.vw_Audit_Stats_Staging_WHS
AS
SELECT
	dbo.ICRUREP_Revenue_Code.[Premium Flag], 
	dbo.ICRUREP_Revenue_Code.[Claim Flag], 
	dbo.ICRUREP_Revenue_Code.[Expense Flag], 
	dbo.ICRUREP_Revenue_Code.[Exchange Diff Flag], 
	dbo.ICRUREP_Revenue_Code.[Reserve Flag], 
	dbo.ZSE3_Statistics_Amount_WHS.[INCAS Amount Code], 
	dbo.ZUMA_Policy_Master_WHS.[Master Sequence], 
	dbo.ZSE3_Statistics_Amount_WHS.[Trn Amt - Clsd Base], 
	dbo.ZSE5_Statistics_Posting_WHS.[Gross/RI Indicator], 
	dbo.ZSE5_Statistics_Posting_WHS.[Accounting Period], 
	dbo.ZUMA_Policy_Master_WHS.[Master Number], 
	dbo.ZUMA_Policy_Master_WHS.[Master Reference], 
	dbo.ZSE5_Statistics_Posting_WHS.[Journal Type], 
	dbo.ZSE5_Statistics_Posting_WHS.[Allocation Status], 
	dbo.ZSE5_Statistics_Posting_WHS.[Stats Ledger Sequence]
FROM         
	dbo.ZSE3_Statistics_Amount_WHS LEFT OUTER JOIN dbo.ICRUREP_Revenue_Code ON 
		dbo.ZSE3_Statistics_Amount_WHS.[INCAS Amount Code] = dbo.ICRUREP_Revenue_Code.[INCAS Amount Code] 
	LEFT OUTER JOIN	dbo.ZSE5_Statistics_Posting_WHS ON 
		dbo.ZSE5_Statistics_Posting_WHS.[GGN Stats Posting Seq] = 
			dbo.ZSE3_Statistics_Amount_WHS.[GGN Stats Posting Seq] AND 
		dbo.ZSE5_Statistics_Posting_WHS.[GGN Stats Header Seq] = 
			dbo.ZSE3_Statistics_Amount_WHS.[GGN Stats Header Seq] 
	LEFT OUTER JOIN	dbo.ZSE0_Statistics_Header_WHS ON 
		dbo.ZSE0_Statistics_Header_WHS.[GGN Stats Header Seq] = 
			dbo.ZSE5_Statistics_Posting_WHS.[GGN Stats Header Seq] 
	LEFT OUTER JOIN	dbo.ZUMA_Policy_Master_WHS ON 
		dbo.ZUMA_Policy_Master_WHS.[Master Number] = dbo.ZSE0_Statistics_Header_WHS.[Master Number] AND 
		dbo.ZUMA_Policy_Master_WHS.[Master Sequence] = dbo.ZSE0_Statistics_Header_WHS.[Master Sequence]




