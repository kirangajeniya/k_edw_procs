CREATE VIEW DBO.LOOKUP_GENIUS_SECURITY_FULL
AS

		SELECT  F1 AS [Reporting Manager Name]
			  , F2 AS [Reporting Manager ID]
			  , F3 AS Department
			  , F4 AS Location
			  , F5 AS [Genius Profile Name]
			  , F6 AS [Genius Profile ID]
			  , F7 AS [Genius Profile Status]
			  , F8 AS [Security Class ID]
			  , F9 AS [Security Class Description]
			  , F10 AS [Security Class Authority]
			  , F11 AS [Claims Limit Type]
			  , F12 AS [Claims Limit Amount]
			  , F13 AS [Authorize Policies and Endorsements]
			  , F14 AS [Authorize Policy/Endorsement Company]
			  , F15 AS [Security Review Date]
			  , F16 AS [ManagerEmail]
		FROM    SRC_GENIUS_DB.dbo.GENATP18B

	



	 
