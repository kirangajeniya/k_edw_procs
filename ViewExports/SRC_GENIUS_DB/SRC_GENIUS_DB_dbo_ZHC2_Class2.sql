




CREATE VIEW dbo.ZHC2_Class2
AS
SELECT     
	C2C2CD AS [Class 2 Code], 
	C2RCID AS [Record Identifier], 
	C2USQ4 AS [Filler Four], 
	C2C2SD AS [Class 2 Short Name], 
	C2C2DS AS [Class 2 Long Name], 
	C2C2K1 AS [Class 2 Column Heading 1], 
	C2C2K2 AS [Class 2 Column Heading 2], 
	C2GPFG AS [Group?], 
	C2C2T1 AS [Class 2 Alt Type 1], 
	C2C2C1 AS [Class 2 Alt Code 1], 
	C2C2T2 AS [Class 2 Alt Type 2], 
	C2C2C2 AS [Class 2 Alt Code 2], 
	C2C2T3 AS [Class 2 Alt Type 3], 
	C2C2C3 AS [Class 2 Alt Code 3], 
	C2C2F1 AS [Class 2 Flag 1], 
	C2C2F2 AS [Class 2 Flag 2], 
	C2C2F3 AS [Class 2 Flag 3], 
	C2C2F4 AS [Class 2 Flag 4]

FROM         AWAC_Staging.dbo.ZHC2DF00_Class2 as ZHC2DF00








