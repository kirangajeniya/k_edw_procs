




CREATE VIEW dbo.ZHC4_Class4
AS
SELECT     
	C4C4CD AS [Class 4 Code], 
	C4RCID AS [Record Identifier], 
	C4USQ4 AS [Filler Four], 
	C4C4SD AS [Class 4 Short Name], 
	C4C4DS AS [Class 4 Long Name], 
	C4C4K1 AS [Class 4 Column Heading 1], 
	C4C4K2 AS [Class 4 Column Heading 2], 
	C4GPFG AS [Group?], 
	C4C4T1 AS [Class 4 Alt Type 1], 
	C4C4C1 AS [Class 4 Alt Code 1], 
	C4C4T2 AS [Class 4 Alt Type 2], 
	C4C4C2 AS [Class 4 Alt Code 2], 
	C4C4T3 AS [Class 4 Alt Type 3], 
	C4C4C3 AS [Class 4 Alt Code 3], 
	C4C4F1 AS [Class 4 Flag 1], 
	C4C4F2 AS [Class 4 Flag 2], 
	C4C4F3 AS [Class 4 Flag 3], 
	C4C4F4 AS [Class 4 Flag 4]

FROM         AWAC_Staging.dbo.ZHC4DF00_Class4 as ZHC4DF00








