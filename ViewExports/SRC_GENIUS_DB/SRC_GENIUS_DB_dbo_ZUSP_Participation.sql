




CREATE VIEW dbo.ZUSP_Participation
AS
SELECT     
	SPGSGN AS [Participation Group No.], 
	SPGPMT AS [Major Participation Type], 
	[Major Participation Type Desc] = 
		case SPGPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	SPGPSQ AS [Participation Group Seq], 
	SPSPSQ AS [Participation Sequence], 
	SPSPMT AS [Minor Participation Type], 
	[Minor Participation Type Desc] = 
		case SPSPMT
		when '1' then 'Major Participant'
		when '2' then 'Minor Participant'
		else '!!Unknown Minor Participation Type!!'
		end,
	SPSPPN AS [Participation Name Code], 
	SPSPAN AS [Agent Name Code], 
	SPAUCD AS [Audit Code], 
	SPSPWL AS [Written Line %], 
	SPSPWA AS [Written Line Amount], 
	SPSPSL AS [Signed Line %], 
	SPSPES AS [Estimated Signing %], 
	SPSPSP AS [Share of Whole %], 
	SPPCOP AS [Written Order %], 
	SPSPUW AS [Participants Reference], 
	SPSPSN AS [Slip Number], 
	SPNDCD AS [UW Class Code], 
	SPSPSG AS [Statement Group], 
	SPMANU AS [Master Number], 
	SPMASE AS [Master Sequence], 
	SPDGSQ AS [Group Deduction Sequence], 
	SPSPMS AS [Major Participant Flag], 
	[Major Participation Flag Desc] = 
		case SPSPMS
		when ' ' then 'No'
		when '1' then 'Yes'
		else '!!Unknown Major Participation Flag!!'
		end,
	SPCOCD AS [INCAS Company Code], 
	SPLECD AS [INCAS Ledger Code], 
	SPACID AS [INCAS 3 Chr Account Code], 
	SPSBCD AS [INCAS Sub Account Code], 
	SPSPAF AS [Account Flag], 
	[Account Flag Desc] = 
		case SPSPAF
		when '1' then 'Yes'
		when '2' then 'No'
		else '!!Unknown Account Flag!!'
		end,
	SPSPNR AS [Net Retained Flag], 
	[Net Retained Desc] = 
		case SPSPNR
		when '1' then 'Yes'
		when '2' then 'No'
		else '!!Unknown Net Retained Flag!!'
		end,
	SPSAUS AS [No. of Units Signed], 
	SPSATS AS [Signed Order %], 
	SPSASF AS [To Stand Flag], 
	SPSPLP AS [LPSO Initial Premium?], 
	SPSPF1 AS [Account Seperately?], 
	[Account Seperately Desc] = 
		case SPSPF1
		when '0' then 'No'
		when '1' then 'Yes'
		else '!!Unknown Account Seperately Flag!!'
		end,
	SPSPF2 AS [Broker/Insurer], 
	[Broker/Insurer Desc] = 
		case SPSPF2
		when '1' then 'Broker'
		when '2' then 'Insurer'
		else '!!Unknown Broker/Insurer!!'
		end,
	SPSPF3 AS [Partpn Processing Flag 3], 
	SPSPF4 AS [Partpn Processing Flag 4], 
	SPRKRS AS [Section Sequence], 
	SPSPDS AS [Date Signed], 
	SPSPRP AS [Related Participant Seq]

FROM         AWAC_Staging.dbo.ZUSPDF00_Participation









