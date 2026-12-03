
CREATE VIEW dbo.MappingIssues_BySystem AS

SELECT System,
	Issue,
	MappedCode,
	MappedCode2,
	EarnedCode,
	EarnedCode2 
FROM 
	Audit.mappingissues
GROUP BY 
	MappedCode,MappedCode2,EarnedCode,EarnedCode2,Issue,System
