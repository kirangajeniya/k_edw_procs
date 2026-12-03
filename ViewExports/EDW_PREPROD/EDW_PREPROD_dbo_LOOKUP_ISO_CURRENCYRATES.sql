CREATE VIEW DBO.LOOKUP_ISO_CURRENCYRATES
AS

	SELECT   
			ExchangeRateDate
			,CurrencyCode
			,ExchangeRate
			,CurrencyDescription
			,ISOCode
			, JoinMonth 
	 FROM EDW_PREPROD.DBO.LOOKUP_GENIUS_CURRENCYRATES 
	



	 
