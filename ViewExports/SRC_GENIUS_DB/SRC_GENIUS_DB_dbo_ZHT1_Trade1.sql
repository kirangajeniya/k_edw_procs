




CREATE VIEW dbo.ZHT1_Trade1
AS
SELECT     
	T1T1CD AS [Trade Code 1], 
	T1USQ4 AS [Filler Four], 
	T1RCID AS [Record Identifier], 
	T1T1SD AS [Trade 1 Short Name], 
	T1T1DS AS [Trade 1 Long Name], 
	T1T1C1 AS [Trade 1 Column Heading 1], 
	T1T1C2 AS [Trade 1 Column Heading 2], 
	T1T1F1 AS [Trade 1 Flag 1], 
	T1T1F2 AS [Trade 1 Flag 2], 
	T1T1F3 AS [Trade 1 Flag 3], 
	T1T1F4 AS [Trade 1 Flag 4], 
	T1GPFG AS [Group ?]
FROM         AWAC_Staging.dbo.ZHT1DF00_Trade1







