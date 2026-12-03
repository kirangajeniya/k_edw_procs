




CREATE VIEW dbo.ZHG1_General1
AS
SELECT    
	G1G1CD AS [General1 Code], 
	G1RCID AS [Record Identified], 
	G1G1DS AS [General1 Code Description], 
	G1G1SD AS [General1 Code Short Desc.], 
	G1G1C1 AS [General1 Col Heading 1], 
	G1G1C2 AS [General1 Col Heading 2], 
	G1G1F1 AS [General1 Flag 1], 
	G1G1F2 AS [General1 Flag 2], 
	G1G1F3 AS [General1 Flag 3], 
	G1G1F4 AS [General1 Flag 4]

FROM         AWAC_Staging.dbo.ZHG1DF00_General1Code







