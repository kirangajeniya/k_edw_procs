




CREATE VIEW dbo.ZHRE_Section_Type
AS
SELECT     
	RERECD AS [Section Type Code], 
	REUSQ5 AS [Filler Five], 
	RERCID AS [Record Identifier], 
	REREDS AS [Section Description], 
	RERESD AS [Section Short Desc.], 
	REREC1 AS [Section Col Heading1], 
	REREC2 AS [Section Col Heading2], 
	REREF1 AS [Section Type Flag 1], 
	REREF2 AS [Section Type Flag 2], 
	REREF3 AS [Section Type Flag 3], 
	REREF4 AS [Section Type Flag 4]

FROM         AWAC_Staging.dbo.ZHREDF00_SectionType







