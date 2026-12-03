




CREATE VIEW dbo.ZHMJ_Master_Major_Type
AS
SELECT     
	MJMJCD AS [Master major Type Code], 
	MJUSQ5 AS [Filler Five], 
	MJRCID AS [Record Identifier], 
	MJMJDS AS [Master Major Type Desc], 
	MJMJSD AS [Master Major Type Sh Desc], 
	MJMJC1 AS [Master Major Type Col H1], 
	MJMJC2 AS [Master Major Type Col H2], 
	MJMAIT AS [Internal Master Type], 
	[Internal Master Type Desc] = 
		case MJMAIT
		when ' ' then 'Inwards'
		when 'F' then 'Facppn'
		when 'G' then 'FacNon-Ppn'
		when 'T' then 'TreatyPpn'
		when 'U' then 'TreatyNon-Ppn'
		when 'D' then 'Direct (Old Value)'
		when 'V' then 'PpnPrem,XLClaim'
		else '!!Unknown Internal Master Type!!'
		end,
	MJMJF1 AS [Master Major Type Flag 1], 
	MJMJF2 AS [Master Major Type Flag 2], 
	MJMJF3 AS [Master Major Type Flag 3], 
	MJMJF4 AS [Master Major Type Flag 4]

FROM         AWAC_Staging.dbo.ZHMJDF00_MasterMajorType








