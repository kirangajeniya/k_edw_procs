
CREATE VIEW [stg].[vwCounterParty]
AS

SELECT DISTINCT Counterparty_ID AS BKey,
				Counterparty_ID ,
				Counterparty_Group ,
				Counterparty_LEI ,
				Counterparty_Code ,
				SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																		 ( ISNULL(CAST(Counterparty_ID AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Counterparty_Group AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Counterparty_LEI AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Counterparty_Code AS VARCHAR(100)),
																		  'NULL')
																		  ))), 3,
								  32) AS HashValue
			FROM AW_SRC.blackrock.awflat_solv2_qrt_data 



