




CREATE VIEW dbo.ZSE5_Statistics_Posting
AS
SELECT     
	E5MINB AS [Stats Ledger Sequence], 
	E5E6CD AS [GGN Stats Posting Seq], 
	E5E0CD AS [GGN Stats Header Seq], 
	E5MPNB AS [Account Master Sequence], 
	E5RZST AS [Entry Complete?], 
	E5R0ST AS [Actve/Inactive Flag], 
	E5RXST AS [Journal Type], 
	[Journal Type Desc] = 
		case E5RXST
		when '1' then 'Cash'
		when '2' then 'Journal'
		when '3' then 'Premium'
		when '4' then 'Claim'
		else '!!Unknown Journal Status!!'
		end,
	E5B300 AS [Cash/Jounal Type Code], 
	[Major Participation Type Desc] = 
		case E5GPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	E5TRRF AS [Transaction Type Code], 
	[Transaction Origin Type Desc] = 
		case E5E0F8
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
	E5GPMT AS [Major Participation Type], 
	E5E0F8 AS [Transaction Origin Flag],
	E5MANU AS [Master Number], 
	E5MASE AS [Master Sequence], 
	E5EDNO AS [Endorsement Number], 
	E5RKRS AS [Section Sequence], 
	E5SDSQ AS [Section Detail Sequence], 
	E5SFEN AS [Section Detail Endmt No.], 
	E5CVSQ AS [Coverage Sequence], 
	E5CVEN AS [Coverage Endorsement No.], 
	E5N1CD AS [Name Code (Assured)], 
	E5G0PY AS [Payee Name Code], 
	E5PRCO AS [Product Code], 
	E5D5BX AS [Pre-Allocation Flag Code], 
	E5CNCD AS [Company Name Code], 
	E5M1CD AS [Original Currency Code], 
	E5M0CD AS [Accounting Currency Code], 
	E5TAJA AS [Payment Surrogate Number], 
	E5TAJB AS [Payment Sequence], 
	E5GRII AS [Gross/RI Indicator], 
	E5DJD1 AS [Entry Date], 
	E5FGTD AS [Transaction Date], 
	E5TAQR AS [Transaction Reference 1], 
	E5TAQS AS [Transaction Reference 2], 
	E5TAQU AS [Settlement Reference], 
	E5PGTX AS [Transaction Description], 
	E5TAQV AS [Audit Number], 
	E5TARK AS [Acc-Base Cosed Rate], 
	E5TARL AS [Acc-Base Closed Rate Oprd], 
	E5TARN AS [Orig-Base Closed Rate], 
	E5TARM AS [Orig-Base Closed Oprd], 
	E5TARC AS [Closed Amount - Original], 
	E5TARA AS [Closed Amount - Accnting], 
	E5TARB AS [Closed Amount - Base], 
	E5TARH AS [Tot Alloc Amt - Original],
	E5TARE AS [Tot Alloc Amt - Accnting], 
	E5TARG AS [Tot Alloc Amt - Base], 
	E5E5AA AS [Sett X/Diff - Accounting], 
	E5E5AB AS [Sett X/Diff - Base], 
	E5N2CD AS [Write-Off Settle Currency], 
	E5B347 AS [Wrt Off Amt - Settled], 
	E5E5A7 AS [Wrt Off Amt - Original], 
	E5E5A8 AS [Wrt Off Amt - Accounting], 
	E5E5A9 AS [Wrt Off Amt - Base], 
	E5TARI AS [Allocation Status], 
	E5E5D1 AS [Last Cash Entry Date], 
	E5E5D2 AS [Last Allocation Date], 
	E5SIDT AS [Settlement Due Date], 
	E5SQTX AS [Accounting Period], 
	E5MMNB AS [Cash Journal Audit Number], 
	E5AKDT AS [Invoice Date], 
	E5OANB AS [Created By Allocation Number], 
	E5NRGU AS [Narrative Group Code], 
	E5ABDT AS [DD Processing Date], 
	E5MNNB AS [DD Reference Number], 
	E5R3ST AS [Collection Method], 
	E5R2ST AS [OSBAL Processing Complete], 
	E5R9ST AS [Statement Print], 
	E5SAST AS [Bank Reconcilliation], 
	E5DEIS AS [Double Entry Item Sequence], 
	E5M2CD AS [Transaction Flag 1 Values], 
	E5OICD AS [Transaction Flag 1 Value], 
	E5M4CD AS [Transaction Flag 2 Values], 
	E5M3CD AS [Transaction Flag 2 Value], 
	E5M6CD AS [Transaction Flag 3 Values], 
	E5M5CD AS [Transaction Flag 3 Value], 
	E5M8CD AS [Transaction Flag 4 Values], 
	E5M7CD AS [Transaction Flag 4 Value], 
	E5NBCD AS [Transaction Flag 5 Values], 
	E5M9CD AS [Transaction Flag 5 Value], 
	E5B340 AS [Transaction Flag 6 Values], 
	E5NCCD AS [Transaction Flag 6 Value], 
	E5E5F1 AS [Stats Summary Paid Upd Sts], 
	E5E5F2 AS [Revenue Account Update Status], 
	E5E5F3 AS [GL Extraction Status], 
	E5E5F4 AS [B/Fwd Entry?], 
	E5E5F5 AS [GGN Stats Pst Proc Flag 5], 
	E5E5F6 AS [SP User Specific Flag 1], 
	E5E5F7 AS [GGN Stats Pst Proc Flag 7], 
	E5E5F8 AS [GGN Stats Pst Proc Flag 8], 
	E5BRNC AS [Name Code 1 (Spare)], 
	E5S1NC AS [Name Code 2 (Spare)], 
	E5S2NC AS [Broker Name Code]

FROM         AWAC_Staging.dbo.ZSE5DF00_StatisticsPosting







