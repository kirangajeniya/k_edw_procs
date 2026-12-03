




CREATE VIEW dbo.ZHMN_Master_Minor_Type
AS
SELECT     
	MNMNCD AS [Master Minor type Code], 
	MNUSQ5 AS [Filler Five], 
	MNRCID AS [Record Identified], 
	MNMNDS AS [Master Minor Type Desc], 
	MNMNSD AS [Master Minor Type Sh Desc], 
	MNMNK1 AS [Master Minor Type Col H 1], 
	MNMNK2 AS [Master Minor Type Col H2], 
	MNMNSS AS [Master Minor Type Status], 
	MNMNF1 AS [Master Minor Type Flag 1], 
	MNMNF2 AS [Master Minor Type Flag 2], 
	[Type Flag 2 Desc] = 
		case MNMNF2
		when ' ' then 'n/a'
		when '1' then 'Quota'
		when '2' then 'Surplus'
		else '!!Unknown Type Flag 2!!'
		end,
	MNMNF3 AS [Master Minor Type Flag 3], 
	[Type Flag 3 Desc] = 
		case MNMNF3
		when ' ' then 'n/a'
		when '1' then 'FacRI'
		when '2' then 'Direct'
		when '3' then 'PPN Treaty'
		when '4' then 'XSL Treaty'
		else '!!Unknown Type Flag 3!!'
		end,
	MNMNF4 AS [Master Minor Type Flag 4],
	[Type Flag 4 Desc] = 
		case MNMNF4
		when '0' then 'None'
		when '1' then 'Outwards Statements'
		when '2' then 'Statistics Split'
		else '!!Unknown Type Flag 3!!'
		end

FROM         AWAC_Staging.dbo.ZHMNDF00_MasterMinorType








