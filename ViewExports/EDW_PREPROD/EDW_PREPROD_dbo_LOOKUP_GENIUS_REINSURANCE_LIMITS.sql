CREATE VIEW DBO.LOOKUP_GENIUS_REINSURANCE_LIMITS
AS


		/*****************************************
		 Added by tq 14-Feb-2011
		 Table required for Genius Ceded Re Analysis
		 
		*****************************************/
		SELECT  maporf COLLATE Latin1_General_CI_AI AS PolicyNumber
			  , COMANU + COMASE COLLATE Latin1_General_CI_AI AS PolicyCode
			  , COPRCO AS ProductCode
			  , COCVLA AS ReinsuranceLimit_Orig
			  , COXSAM AS ReinsuranceExcessOf_Orig
			  , CORAAM AS ReinsuranceAttachment_Orig
			  , COEAEA AS ExchangeRate
			  , COOGCU COLLATE Latin1_General_CI_AI AS OriginalCurrency
			  , COCVLA * COEAEA AS ReinsuranceLimit_USD
			  , COXSAM * COEAEA AS ReinsuranceExcessOf_USD
			  , CORAAM * COEAEA AS ReinsuranceAttachment_USD
			  , COCVPR AS CessionPercent
		FROM    SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
				INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zuma.MAMANU = COMANU AND COMASE = MAMASE
		WHERE    COCTCO = 'ri'


	



	 
