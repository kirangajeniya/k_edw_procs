




CREATE VIEW dbo.ZHRG_Risk_Grade
AS
SELECT     
	RGRGCD AS [Risk Grade Code], 
	RGUSQ5 AS [Filler Five], 
	RGRCID AS [Record Identifier], 
	RGRGDS AS [Risk Grade Description], 
	RGRGSD AS [Risk Grade Short Desc.], 
	RGRGK1 AS [Risk Grade Col Heading 1], 
	RGRGK2 AS [Risk Grade Col Heading 2], 
	RGRGRA AS [Reinstatement Applied Flag], 
	RGRGF1 AS [Risk Grade Flag 1], 
	RGRGF2 AS [Risk Grade Flag 2], 
	RGRGF3 AS [Risk Grade Flag 3], 
	RGRGF4 AS [Risk Grade Flag 4]

FROM         AWAC_Staging.dbo.ZHRGDF00_RiskGrade







