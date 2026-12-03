
CREATE VIEW [stg].[vwIssuer]
AS


SELECT DISTINCT COALESCE(Issuer_LEI, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																		 ( ISNULL(CAST(Issuer_Name AS VARCHAR(100)),
																		  'NULL')
																		  ))), 3,
								  32), 'NULL Reference') AS BKey 
				, COALESCE(Issuer_LEI, 'NULL Reference') AS IssuerLei
				, COALESCE(Issuer_Name, 'NULL Reference') AS IssuerName
				, COALESCE(CONVERT(NUMERIC(4,2) ,Issuer_Sector), -1) AS IssuerSector
				, COALESCE(Issuer_Country, 'XX') AS IssuerCountry
				, COALESCE(Parent_Issuer_Name, 'NULL Reference') AS ParentIssuerName	
				, COALESCE(Ult_Issuer_LEI, 'NULL Reference') AS UltimateIssuerLei
				, COALESCE(Issuer_Code_Type, -1) AS IssuerCodeType
				, COALESCE(Ult_Issuer_Code_Type, -1) AS UltimateIssuerCodeType
				, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
																		 ( ISNULL(CAST(Issuer_LEI AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Issuer_Name AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Issuer_Sector AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Issuer_Country AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Parent_Issuer_Name AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Ult_Issuer_LEI AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Issuer_Code_Type AS VARCHAR(100)),
																		  'NULL')
																		  + ISNULL(CAST(Ult_Issuer_Code_Type AS VARCHAR(100)),
																		  'NULL')
																		  ))), 3,
								  32) AS HashValue
			FROM AW_SRC.blackrock.awflat_solv2_qrt_data


