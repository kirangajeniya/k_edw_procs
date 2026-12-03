




CREATE VIEW dbo.ZHC1_Class1
AS
SELECT     
	C1C1CD AS [Class 1 Code], 
	C1RCID AS [Record Identifier], 
	C1USQ4 AS [Filler Four], 
	C1C1SD AS [Class 1 Short Name], 
	C1C1DS AS [Class 1 Long Name], 
	C1C1K1 AS [Class 1 Column Heading 1], 
	C1C1K2 AS [Class 1 Column Heading 2], 
	C1GPFG AS [Group?], 
	C1C1T1 AS [Class 1 Alt Type 1], 
	C1C1C1 AS [Class 1 Alt Code 1], 
	C1C1T2 AS [Class 1 Alt Type 2], 
	C1C1C2 AS [Class 1 Alt Code 2], 
	C1C1T3 AS [Class 1 Alt Type 3], 
	C1C1C3 AS [Class 1 Alt Code 3], 
	C1C1F1 AS [Class 1 Flag 1], 
	C1C1F2 AS [Class 1 Flag 2], 
	C1C1F3 AS [Class 1 Flag 3], 
	C1C1F4 AS [Class 1 Flag 4]

FROM         AWAC_Staging.dbo.ZHC1DF00_Class1 as ZHC1DF00








