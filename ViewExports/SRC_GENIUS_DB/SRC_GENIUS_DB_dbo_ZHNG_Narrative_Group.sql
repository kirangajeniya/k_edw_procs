




CREATE VIEW dbo.ZHNG_Narrative_Group
AS
SELECT     
	ZHNGDF00.NGNRGU AS [Narrative Group Code], 
	ZHNGDF00.NGNRFT AS [Narrative File Type], 
	[Narrative File Type Desc] = 
		case ZHNGDF00.NGNRFT
		when ' ' then 'AS/400 Narrative'
		when '1' then 'PC Narrative'
		else '!!Narrative File Type!!'
		end,
	ZHNGDF00.NGDCPT AS [Document Path], 
	ZHNGDF00.NGNP01 AS [Narr Group Flag 1 (Spare)], 
	ZHNGDF00.NGNP02 AS [Narr Group Flag 2 (Spare)], 
	ZHNGDF00.NGNP03 AS [Narr Group Flag 3 (Spare)], 
	ZHNGDF00.NGNP04 AS [Narr Group Flag 4 (Spare)], 
	ZHNGDF00.NGNP05 AS [Narr Group Flag 5 (Spare)], 
	ZHNGDF00.NGNP06 AS [Narr Group Flag 6 (Spare)], 
	ZHNGDF00.NGNP07 AS [Narr Group Flag 7 (Spare)], 
	ZHNGDF00.NGNP08 AS [Narr Group Flag 8 (Spare)], 
	ZHNGDF00.NGNP09 AS [Narr Group Flag 9 (Spare)], 
	ZHNGDF00.NGNP10 AS [Narr Group Flag 10 (Spare)]
FROM         AWAC_Staging.dbo.ZHNGDF00_NarrativeGroup as ZHNGDF00








