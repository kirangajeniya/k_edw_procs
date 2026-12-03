




CREATE VIEW dbo.ZHKT_Coverage_Type
AS
SELECT     
	KTCTCC AS [Coverage Category], 
	[Coverage Category Desc] = 
		case KTCTCC
		when 'INT' then 'Interest'
		when 'PER' then 'Peril'
		when 'TOT' then 'Total'
		else '!!Unknown Coverage Category!!'
		end,
	KTCTCO AS [Coverage Type Code], 
	KTUSQ1 AS [Filler one], KTRCID AS [Record Identifier], 
	KTCTSN AS [Coverage Type Short Name], 
	KTCTLN AS [Coverage Type Lng Name], 
	KTCTH1 AS [Coverage Type Col Head 1], 
	KTCTH2 AS [Coverage Type Col Head 2], 
	KTCTN1 AS [Coverage Type Flag 1], 
	KTCTN2 AS [Coverage Type Flag 2], 
	KTCTN3 AS [Coverage Type Flag 3], 
	KTCTN4 AS [Coverage Type Flag 4]

FROM         AWAC_Staging.dbo.ZHKTDF00_CoverageType







