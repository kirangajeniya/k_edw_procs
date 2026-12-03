




CREATE VIEW dbo.ZHT2_Trade2
AS
SELECT     
	T2T2CD AS [Trade Code 1], 
	T2USQ4 AS [Filler Four], 
	T2RCID AS [Record Identifier], 
	T2T2SD AS [Trade 2 Short Name], 
	T2T2DS AS [Trade 2 Long Name], 
	T2T2C1 AS [Trade 2 Column Heading 1], 
	T2T2C2 AS [Trade 2 Column Heading 2], 
	T2T2F1 AS [Trade 2 Flag 1], 
	T2T2F2 AS [Trade 2 Flag 2], 
	T2T2F3 AS [Trade 2 Flag 3], 
	T2T2F4 AS [Trade 2 Flag 4], 
	T2GPFG AS [Group ?]
FROM         AWAC_Staging.dbo.ZHT2DF00_Trade2








