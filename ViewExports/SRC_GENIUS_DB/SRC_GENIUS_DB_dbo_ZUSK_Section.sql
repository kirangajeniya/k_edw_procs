




CREATE VIEW dbo.ZUSK_Section
AS
SELECT     
	ZUSKDF00.SKMANU AS [Master Number], 
	ZUSKDF00.SKMASE AS [Master Sequence], 
	ZUSKDF00.SKRKRS AS [Section Sequence], 
	ZUSKDF00.SKMALC AS [Major Limit Covered ?],                       
	ZUSKDF00.SKSEF1 AS [Section Processing Flag 1], 
	ZUSKDF00.SKSEF2 AS [Section Processing Flag 2], 
	ZUSKDF00.SKSEF3 AS [Section Processing Flag 3], 
	ZUSKDF00.SKSEF4 AS [Section Processing Flag 4], 
	ZUSKDF00.SKRBCD AS [Risk Basis Code], 
	ZUSKDF00.SKSEPD AS [Section Product Code], 
	ZUSKDF00.SKSEPQ AS [Section Product Sequence], 
	ZUSKDF00.SKRECD AS [Section Type Code], 
	ZUSKDF00.SKSXCD AS [Sub-Section Type Code], 
	ZUSKDF00.SKSENG AS [Section Narrative Code], 
	ZUSKDF00.SKDGSQ AS [Deduction Group Sequence], 
	ZUSKDF00.SKSKDS AS [Section Start Date], 
	ZUSKDF00.SKSKDE AS [Section End Date], 
	ZUSKDF00.SKFICD AS [FIL Code], 
	ZUSKDF00.SKACCR AS [Main A/C Currency Code], 
	ZUSKDF00.SKSKTL AS [Section Title], 
	ZUSKDF00.SKSARI AS [No of Reinstatements], 
	ZUSKDF00.SKSERG AS [Reinstatement Narr. Group], 
	ZUSKDF00.SKSKLF AS [Sub-Section LPSO Flag], 
	ZUSKDF00.SKGSGN AS [Partcipation Group No.], 
	ZUSKDF00.SKSKMS AS [Section Maintenance Status], 
	[Section Maintenance Status Desc] = 
		case ZUSKDF00.SKSKMS
		when '0' then 'Previous Status'
		when '1' then 'Current'
		when '2' then 'Cancelled'
		else '!!Unknown Section Maintenance Status Type!!'
		end,
	ZUSKDF00.SKGPMT AS [Major Participation Type], 
	[Major Participation Type Desc] = 
		case ZUSKDF00.SKGPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Cusomer Group'
		when '4' then 'RI on RI'
		else '!!IUnknown Major Participation Type!!'
		end,
	ZUSKDF00.SKSKYS AS [Main Synd Part Grup Seq], 
	ZUSKDF00.SKSKYP AS [Main Synd Partpn Sequence]

FROM         AWAC_Staging.dbo.ZUSKDF00_Section as ZUSKDF00








