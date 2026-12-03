




CREATE  VIEW dbo.ZSE4_Statistics_RI_WHS
AS
SELECT     
	E4E0CD AS [GGN Stats Header Seq], 
	E4E2CD AS [GGN Stats Section Seq], 
	E4E4CD AS [GGN Stats RI Seq], 
	E4RIMN AS [RI Master Number], 
	E4RIMS AS [RI Master Sequence], 
	E4RISS AS [RI Section Sequence], 
	E4RIFC AS [RI Internal Master Type], 
	[Internal Master Type Desc] = 
		case E4RIFC
		when ' ' then 'Inwards'
		when 'F' then 'Facppn'
		when 'G' then 'FacNon-Ppn'
		when 'T' then 'TreatyPpn'
		when 'U' then 'TreatyNon-Ppn'
		when 'D' then 'Direct (Old Value)'
		when 'V' then 'PpnPrem,XLClaim'
		else '!!Unknown Internal Master Type!!'
		end,
	E4SSRI AS [RI Level Flag], 
	E4E4F1 AS [GGN Stats RI Proc Flag 1], 
	E4E4F2 AS [GGN Stats RI Proc Flag 2], 
	E4E4F3 AS [GGN Stats RI Proc Flag 3], 
	E4E4F4 AS [GGN Stats RI Proc Flag 4], 
	E4E4F5 AS [GGN Stats RI Proc Flag 5], 
	E4E4F6 AS [GGN Stats RI Proc Flag 6], 
	E4E4F7 AS [GGN Stats RI Proc Flag 7], 
	E4E4F8 AS [GGN Stats RI Proc Flag 8]
FROM         AWAC_Staging.dbo.ZSE4DF00_StatisticsRI_WHS











