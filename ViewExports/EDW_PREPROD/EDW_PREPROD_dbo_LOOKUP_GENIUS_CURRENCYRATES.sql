

CREATE VIEW [dbo].[LOOKUP_GENIUS_CURRENCYRATES]
AS

SELECT 
		LTRIM(RTRIM(ExchangeRateDate)) ExchangeRateDate
		,CurrencyCode
		,ExchangeRate
		,CurrencyDescription
		,ISOCode
		, CASE WHEN ExchangeRateDate <> '*CURRENT' THEN LEFT(CONVERT(VARCHAR(10) , DATEADD(mm, 1, ExchangeRateDate + '/01'), 111), 7)
													ELSE JoinMonth
													END JoinMonth 
			FROM (

						SELECT     DISTINCT
								CONVERT(VARCHAR(255) , CASE ZACJ.CJD5E9
														 WHEN '*CURRENT' THEN ZACJ.CJD5E9
														 ELSE LEFT(ZACJ.CJD5E9 , 4) + '/' + RIGHT(LEFT(ZACJ.CJD5E9 ,
																					  7) , 2)
													   END) COLLATE Latin1_GENERAL_CI_AI AS ExchangeRateDate
							  , CONVERT(VARCHAR(255) , ZACJ.CJCUCD) COLLATE Latin1_GENERAL_CI_AI AS CurrencyCode
							  , ZACJ.CJD5FF AS ExchangeRate
							  , CONVERT(VARCHAR(255) , ZACA.CAT8TX) COLLATE Latin1_GENERAL_CI_AI AS CurrencyDescription
							  , CONVERT(VARCHAR(255) , ZACA.CAPGCD) COLLATE Latin1_GENERAL_CI_AI AS ISOCode
							, NULL AS JoinMonth
						FROM    SRC_GENIUS_DB.dbo.ZACJDF00_CurrencyRateTable ZACJ
								INNER JOIN SRC_GENIUS_DB.dbo.ZACADF00_CurrencyCode ZACA ON ZACJ.CJCNCD = ZACA.CACNCD AND ZACJ.CJCUCD = ZACA.CACUCD
						WHERE   ( CACNCD = 'AWAC' )
						
					UNION ALL
						
						SELECT 
								ExchangeRateDate
								,CurrencyCode
								,ExchangeRate
								,CurrencyDescription
								,ISOCode
								,JoinMonth
						FROM AW_SRC.static_data.lookup_genius_currencyrates
						
					) AS currencyrates


	 
	 
	 
	

