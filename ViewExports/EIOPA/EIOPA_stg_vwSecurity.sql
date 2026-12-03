
CREATE VIEW [stg].[vwSecurity]
AS

SELECT DISTINCT Security_ID AS BKey,
				Security_ID ,
				CAST(Security_ID_Type AS INT) AS Security_ID_Type,
				Security_Group ,
				Security_Type ,
				CAST(COALESCE(Counterparty_ID, -1) AS VARCHAR(30)) AS Counterparty_ID,
				Cusip ,
				Position ,
				Geographical ,
				AG_Issue ,
				Price_Source ,
				Maturity ,
				SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																		 ( ISNULL(CAST(Security_ID AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Security_ID_Type AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Security_Group AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Security_Type AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Counterparty_ID AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Cusip AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Position AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Geographical AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(AG_Issue AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Price_Source AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Maturity AS VARCHAR(100)),
																		  'NULL')
																		  ))), 3,
								  32) AS HashValue
			FROM AW_SRC.blackrock.awflat_solv2_qrt_data 				


