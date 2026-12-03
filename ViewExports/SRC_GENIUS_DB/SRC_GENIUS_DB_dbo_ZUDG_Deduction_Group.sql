




CREATE VIEW dbo.ZUDG_Deduction_Group
AS
SELECT     
	DGMANU AS [Master Number], 
	DGMASE AS [Master Sequence], 
	DGDGSQ AS [Deduction Group Sequence], 
	DGDGNG AS [Ded Grp Narrative Grp Code],
	DGDGNM AS [Deduction Group Name], 
	DGPRCO AS [Product Code], 
	DGKPSQ AS [Product Sequence], 
	DGKKGC AS [Product Ded Group Code]

FROM         AWAC_Staging.dbo.ZUDGDF00_DeductionGroup







