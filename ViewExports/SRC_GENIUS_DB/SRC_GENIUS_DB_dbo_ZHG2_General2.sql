




CREATE VIEW dbo.ZHG2_General2
AS
SELECT    
	G2G2CD AS [General2 Code], 
	G2RCID AS [Record Identified], 
	G2G2DS AS [General2 Code Description], 
	G2G2SD AS [General2 Code Short Desc.], 
	G2G2C1 AS [General2 Col Heading 1], 
	G2G2C2 AS [General2 Col Heading 2], 
	G2G2F1 AS [General2 Flag 1], 
	G2G2F2 AS [General2 Flag 2], 
	G2G2F3 AS [General2 Flag 3], 
	G2G2F4 AS [General2 Flag 4]

FROM         AWAC_Staging.dbo.ZHG2DF00_General2Code








