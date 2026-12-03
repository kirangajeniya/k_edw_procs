
CREATE VIEW [dbo].[SSRFCNV] as 
select

			[SUN_DB],
			[CODE],
			[PERIOD],
			[FROM_ACCT],
			[LOOKUP],
			[UPDATED],
			[TO_ACCT],
			[NAME],
			[OPERATOR],
			[RATE],
			[DEC_PLACES],
			[NET_ACCT_REAL],
			[LOSS_ACCT_REAL],
			[GAIN_ACCT_REAL],
			[RATE_2],
			[RATE_3],
			[RATE_4],
			[RATE_5],
			[RATE_6],
			[CURRENCY],
			[NET_ACCT_NON_REAL],
			[LOSS_ACCT_NON_REAL],
			[GAIN_ACCT_NON_REAL],
			[EURO_RATE]  
		from AW_SRC.[sun].[SSRFCNV] 


