




CREATE VIEW dbo.ZUSF_Section_Detail
AS
SELECT     
	ZUSFDF00.SFMANU AS [Master Number], 
	ZUSFDF00.SFMASE AS [Master Sequence], 
	ZUSFDF00.SFRKRS AS [Section Sequence], 
	ZUSFDF00.SFSDSQ AS [Section Detail Sequence], 
	ZUSFDF00.SFSFF1 AS [Sec. Det. Processing Flg1], 
	ZUSFDF00.SFSFF2 AS [Sec. Det. Processing Flg2], 
	ZUSFDF00.SFSFF3 AS [Sec. Det. Processing Flg3], 
	ZUSFDF00.SFSFF4 AS [Sec. Det. Processing Flg4], 
	ZUSFDF00.SFSFEN AS [Section Detail Endmt. No], 
	ZUSFDF00.SFSFDS AS [Section Detail Start Date], 
	ZUSFDF00.SFSFDE AS [Section Detail End Date], 
	ZUSFDF00.SFSFMS AS [Sec. Det. Maintenance Status], 
	[Sec. Det. Maintenance Status Desc] = 
		case ZUSFDF00.SFSFMS
		when '0' then 'Previous'
		when '1' then 'Current'
		when '2' then 'Cancelled'
		else '!!Unknown Sec. Det. Maintenance StatusType!!'
		end,
	ZUSFDF00.SFSFTL AS [Section Detail Title], 
	ZUSFDF00.SFPRCO AS [Product Code], 
	ZUSFDF00.SFKPSQ AS [Product Sequence], 
	ZUSFDF00.SFSFMT AS [Sec. Det. Major Type Code], 
	ZUSFDF00.SFSFIT AS [Sec. Det. Minor Type Code], 
	ZUSFDF00.SFSFNG AS [Sec. Det. Narrative Group], 
	ZUSFDF00.SFDGSQ AS [Deduction Group Sequence], 
	ZUSFDF00.SFRGCD AS [Risk Grade Code], 
	ZUSFDF00.SFC1CD AS [Class 1 Code], 
	ZUSFDF00.SFC2CD AS [Class 2 Code], 
	ZUSFDF00.SFC3CD AS [Class 3 Code], 
	ZUSFDF00.SFC4CD AS [Class 4 Code], 
	ZUSFDF00.SFG1CD AS [General1 Code], 
	ZUSFDF00.SFG2CD AS [General2 Code], 
	ZUSFDF00.SFT1CD AS [Trade 1 Code], 
	ZUSFDF00.SFT2CD AS [Trade 2 Code], 
	ZUSFDF00.SFA1CD AS [First Area Code], 
	ZUSFDF00.SFA2CD AS [Second Area Code], 
	ZUSFDF00.SFA3CD AS [Third Area Code], 
	ZUSFDF00.SFSFAF AS [Adjustment Due Flag], 
	ZUSFDF00.SFSFAR AS [Adjustment Recvd Flag], 
	ZUSFDF00.SFSFL1 AS [S D Fg 1 Values List Code], 
	ZUSFDF00.SFSFV1 AS [S D Flag 1], 
	ZUSFDF00.SFSFL2 AS [S D Fg 2 Values List Code], 
	ZUSFDF00.SFSFV2 AS [S D Flag 2], 
	ZUSFDF00.SFSFL3 AS [S D Fg 3 Values List Code], 
	ZUSFDF00.SFSFV3 AS [S D Flag 3], 
	ZUSFDF00.SFSFL4 AS [S D Fg 4 Values List Code], 
	ZUSFDF00.SFSFV4 AS [S D Flag 4], 
	ZUSFDF00.SFSFL5 AS [S D Fg 5 Values List Code], 
	ZUSFDF00.SFSFV5 AS [S D Flag 5], 
	ZUSFDF00.SFSFL6 AS [S D Fg 6 Values List Code], 
	ZUSFDF00.SFSFV6 AS [S D Flag 6], 
	ZUSFDF00.SFSFRT AS [Adjustable Rate]
FROM         AWAC_Staging.dbo.ZUSFDF00_SectionDetail as ZUSFDF00








