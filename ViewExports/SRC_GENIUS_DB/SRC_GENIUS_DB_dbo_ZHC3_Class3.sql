




CREATE VIEW dbo.ZHC3_Class3
AS
SELECT     
	C3C3CD AS [Class 3 Code], 
	C3RCID AS [Record Identifier], 
	C3USQ4 AS [Filler Four], 
	C3C3SD AS [Class 3 Short Name], 
	C3C3DS AS [Class 3 Long Name], 
	C3C3K1 AS [Class 3 Column Heading 1], 
	C3C3K2 AS [Class 3 Column Heading 2], 
	C3GPFG AS [Group?], 
	C3C3T1 AS [Class 3 Alt Type 1], 
	C3C3C1 AS [Class 3 Alt Code 1], 
	C3C3T2 AS [Class 3 Alt Type 2], 
	C3C3C2 AS [Class 3 Alt Code 2], 
	C3C3T3 AS [Class 3 Alt Type 3], 
	C3C3C3 AS [Class 3 Alt Code 3], 
	C3C3F1 AS [Class 3 Flag 1], 
	C3C3F2 AS [Class 3 Flag 2], 
	C3C3F3 AS [Class 3 Flag 3], 
	C3C3F4 AS [Class 3 Flag 4]

FROM         AWAC_Staging.dbo.ZHC3DF00_Class3 as ZHC3DF00









