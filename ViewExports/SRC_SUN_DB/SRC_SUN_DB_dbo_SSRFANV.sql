CREATE VIEW [dbo].[SSRFANV] as 
	select 
		[SUN_DB],
		[CATEGORY],
		[CODE],
		[LOOKUP],
		[UPDATED],
		[NAME],
		[PROHB_POST],
		[BUDGET_CHECK],
		[BUDGET_STOP],
		[DATA_1]  
	from AW_SRC.[sun].[SSRFANV]
	

