CREATE VIEW dbo.ZSE0_Statistics_Header_WHS
AS
SELECT     
	E0E0CD AS [GGN Stats Header Seq], 
	E0MANU AS [Master Number], 
	E0MASE AS [Master Sequence], 
	E0MAEO AS [Master Endorsement Number], 
	E0EDNO AS [Endorsement Number], 
	E0FANO AS [Claim Master Code], 
	E0NRGU AS [Narrative Group Code], 
	E0COCD AS [INCAS Company Code], 
	E0SMTY AS [INCAS Statement Type], 
	E0TRCD AS [INCAS Transaction Code], 
	E0DJD1 AS [Entry Date], E0DJQ1 AS [Entry Time], 
	E0CVAC AS [A/C Currency Code], 
	E0OGCU AS [Currency of Amounts], 
	E0FGTD AS [Transaction Date], 
	E0FCRP AS [Reporting Date], 
	E0PRCO AS [Product Code], 
	E0KPSQ AS [Product Sequence], 
	E0UWYR AS [Underwriting Year], 
	E0MJCD AS [Master Major Type Code], 
	E0MNCD AS [Master Minor Type Code], 
	E0MAIT AS [Internal Master Type], 
	[Internal Master Type Desc] = 
		case E0MAIT
		when ' ' then 'Inwards'
		when 'F' then 'Facppn'
		when 'G' then 'FacNon-Ppn'
		when 'T' then 'TreatyPpn'
		when 'U' then 'TreatyNon-Ppn'
		when 'D' then 'Direct (Old Value)'
		when 'V' then 'PpnPrem,XLClaim'
		else '!!Unknown Internal Master Type!!'
		end,
	E0MAIO AS [Inwards/Outwards Flag], 
	[Inwards/Outwards Flag Desc] = 
		case E0MAIO
		when '1' then 'Inwards'
		when '2' then 'Outwards'
		else '!!Unknown Inwards/Outwards Flag!!'
		end,
	E0PNSN AS [Assured Name Code], 
	E0BRNC AS [Broker Name Code], 
	E0E0N1 AS [Master name 1 Name Code], 
	E0E0N2 AS [Master Name 2 Name Code], 
	E0CNCD AS [Company Name Code], 
	E0DPCD AS [Department Code], 
	E0MABN AS [Branch Name Code], 
	E0CYOR AS [Country of Origin], 
	E0MA1W AS [Mast Fg 1 Value List Code], 
	E0MA1V AS [Master Flag 1], 
	E0MA2W AS [Mast Fg 2 Value List Code], 
	E0MA2V AS [Master Flag 2], 
	E0MA3W AS [Mast Fg 3 Value List Code], 
	E0MA3V AS [Master Flag 3], 
	E0E0F1 AS [Stats Upd Sts Flag], 
	[Stats Upd Sts Flag Desc] = 
		case E0E0F1
		when '0' then 'Stats Update Incomplete'
		when '1' then 'Stats Update Complete'
		else '!!Unknown Stats Upd Sts Flag!!'
		end,
	E0E0F2 AS [Daybook Print Sts Flg], 
	E0E0F3 AS [Stats Summary Upd Sts Flg], 
	E0E0F4 AS [INCAS Log Upd Sts Flag], 
	E0E0F5 AS [GGN Stats Hdr Calc Flag], 
	E0E0F6 AS [Unearned Prm Calc Flag], 
	E0E0F7 AS [Actual/Estimate Trn Flag], 
	[Actual/Estimate Trn Flag Desc] = 
		case E0E0F7
		when 'A' then 'Actual'
		when 'C' then 'Periodic Estimate'
		when 'D' then 'Interim Estimate'
		when 'B' then 'Beginning of Year Balance'
		when 'E' then 'Reported UPR'
		when 'F' then 'Automatic Est. Negate'
		else '!!Unknown Actual/Estimate Trn Flag!!'
		end,
	E0E0F8 AS [Transction Origin Flag], 
	[Transaction Origin Type Desc] = 
		case E0E0F8
		when 'A' then 'Manual Premiums'
		when 'B' then 'Semi Automatic Premium'
		when 'C' then 'Automatic Premium'
		when 'D' then 'Manual Claim'
		when 'E' then 'LIRMA Premium'
		when 'F' then 'LIRMA Treaty'
		when 'G' then 'LIRMA Claim'
		when 'Z' then 'Automatic Negate'
		when 'H' then 'Batch Renewal Premium'
		when 'I' then 'Conversion Data'
		when 'J' then 'Estimate'
		when 'K' then 'ILU Claim'
		when 'L' then 'ILU Premium'
		when 'M' then 'ILU Treaty'
		when 'O' then 'Outwards Statement'
		when 'P' then 'Portfolio Transfer'
		when 'N' then 'Exchange Difference'
		when 'Q' then 'Cash / Journal Entry'
		when 'R' then 'Allocation Write-Off'
		when 'U' then 'Payment Request'
		when 'X' then 'DD Extract'
		when 'S' then 'Allocation Finalization'
		when 'T' then 'Split Cash Journal'
		when '1' then 'DD Unpaid'
		when 'V' then 'Journal Transfer'
		when 'W' then 'Allocation Payment Rqst'
		when '2' then 'OSBAL Processing'
		when '3' then 'Create Contra'
		when 'Y' then 'Revenue Posting'
		when '4' then 'Allocation Session'
		when '6' then 'Re-Issue Cash'
		when '5' then 'GIRO Payment'
		when '7' then 'Statement Print'
		when '@' then 'Period End'
		when '#' then 'Script Premium Request'
		when '8' then 'Auto Refund Cash'
		when '+' then 'Special Deduction'
		when '9' then 'R/I Relrease'
		when '&' then 'Reserve transfer'
		when '-' then 'Other (usually customer specified'
		else '!!Unknown Transaction Origin Type!!'
		end,
	E0E0F9 AS [GGN Stats Hdr Prc Flag 9], 
	E0E0FA AS [GGN Stats Hdr Prc Flag 10], 
	E0E0FB AS [GGN Stats Hdr Prc Flag 11], 
	E0E0FC AS [GGN Stats Hdr Prc Flag 12], 
	E0E0C1 AS [GGN 1st Ins Stats Hdr Seq], 
	E0E0C2 AS [GGN Revd by Stats Hdr Seq]

FROM         AWAC_Staging.dbo.ZSE0DF00_StatisticsHeader_WHS












