CREATE VIEW dbo.ZSE3_Statistics_Amount_WHS
AS
SELECT    
	E3E0CD AS [GGN Stats Header Seq], 
	E3E2CD AS [GGN Stats Section Seq], 
	E3E3CD AS [GGN Stats Amount Seq], 
	E3E6CD AS [GGN Stats Posting Seq], 
	E3GPMT AS [Major Participation Group], 
	[Major Participation Type Desc] = 
		case E3GPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	E3SPPN AS [Participant Name Code], 
	E3SPSP AS [Share of Whole %], 
	E3E4CD AS [GGN Stats RI Seq], 
	E3AMCD AS [INCAS Amount Code], 
	E3E3TG AS [INCAS Trans Group Seq], 
	E3E3A1 AS [Trn Amt - clsd Original], 
	E3E3A2 AS [Trn Amt - Clsd Accounting], 
	E3E3A3 AS [Trn Amt - Clsd Base], 
	E3E3SF AS [Credit/Debit Flag], 
	[Credit/Debit Desc] = 
		case E3E3SF
		when '-' then 'Debit'
		when '+' then 'Credit'
		else '!!Uknown Credit/Debit Flag!!'
		end,
	E3E3F1 AS [GGN Stats Amt Proc Flag 1], 
	E3E3F2 AS [GGN Stats Amt Proc Flag 2], 
	E3E3F3 AS [GGN Stats Amt Proc Flag 3], 
	E3E3F4 AS [GGN Stats Amt Proc Flag 4], 
	E3E3F5 AS [GGN Stats Amt Proc Flag 5], 
	E3E3F6 AS [GGN Stats Amt Proc Flag 6], 
	E3E3F7 AS [GGN Stats Amt Proc Flag 7], 
	E3E3F8 AS [GGN Stats Amt Proc Flag 8]
FROM         AWAC_Staging.dbo.ZSE3DF00_StatisticsAmount_WHS












