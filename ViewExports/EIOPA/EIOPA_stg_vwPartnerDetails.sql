
CREATE VIEW stg.vwPartnerDetails
AS


			SELECT DISTINCT UPPER(LEFT(REPLACE(Position,' ',''), 4) 
					+ CONVERT(VARCHAR(32), LEN(Position))
					+ SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
						( ISNULL(CAST(Position AS VARCHAR(100)),
						'NULL')
						))), 3, 4)) AS BKey
				, UPPER(LEFT(REPLACE(Position,' ',''), 4) 
					+ CONVERT(VARCHAR(32), LEN(Position))
					+ SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
						( ISNULL(CAST(Position AS VARCHAR(100)),
						'NULL')
						))), 3, 4)) AS PartnerCode
				, Position AS PartnerName
				, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
						( ISNULL(CAST(Position AS VARCHAR(100)),
						'NULL')
						))), 3, 32) AS HashValue
			FROM AW_SRC.blackrock.awflat_solv2_qrt_data


