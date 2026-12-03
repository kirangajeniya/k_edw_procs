




CREATE VIEW dbo.ZNNA_Central_Name
AS
SELECT     
	ZNNADF00.NANACD AS [Name Code], 
	ZNNADF00.NANRGU AS [Narrative Group Code], 
	ZNNADF00.NARCID AS [Record Identfier], 
	ZNNADF00.NANANM AS [List Name], 
	ZNNADF00.NANAFG AS [Person Company Flag],
	[Name Type Desc] = 
		case ZNNADF00.NANAFG
		when '1' then 'Company'
		when '2' then 'Person'
		when '3' then 'Vessel'
		when '4' then 'Aircraft'
		else '!!Unknown Name Type!!'
		end

FROM         AWAC_Staging.dbo.ZNNADF00_Name as ZNNADF00








