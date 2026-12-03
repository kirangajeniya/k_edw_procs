
CREATE VIEW kalido.att_ORIGN_BRKR
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as ORIGN_BRKR_LEGAL_NM, 
			AddressName as ORIGN_BRKR_ADDR_NM,
			Address as ORIGN_BRKR_ADDR, 
			PostalCode as ORIGN_BRKR_POSTAL_CD, 
			Fortune500 as ORIGN_BRKR_FORTUNE_500, 
			MarketCapital as ORIGN_BRKR_MKT_CAP, 
			AnnualRevenue as ORIGN_BRKR_ANN_REV, 
			DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
			PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
			FaxNumber as ORIGN_BRKR_FAX_NBR, 
			Ticker as ORIGN_BRKR_TICKER, 
			AMBestRating as ORIGN_BRKR_AM_BEST,
			DomicileRegionName as ORIGN_BRKR_REG, 
			DomicileCountryName as ORIGN_BRKR_CTRY,
			DomicileStateName as ORIGN_BRKR_ST, 
			NAIC as ORIGN_BRKR_NAIC,
			AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
			ISNULL(N8AT04,'') AS SL_Licence_No,
			ISNULL(N8AT05,'') AS SLA_Number,
			EMailAddress,
			Zone,
			getdate() as TRANSACTION_DATE
--'01/01/2001 00:00:00' as TRANSACTION_DATE
FROM edw_staging.genius.Company 
LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails ON companycode=n8nacd AND N8NUCD='SBP'
WHERE OriginalBrokerFlag = 'Y'
UNION ALL 
  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as ORIGN_BRKR_LEGAL_NM, 
			AddressName as ORIGN_BRKR_ADDR_NM,
			Address as ORIGN_BRKR_ADDR, 
			PostalCode as ORIGN_BRKR_POSTAL_CD, 
			Fortune500 as ORIGN_BRKR_FORTUNE_500, 
			MarketCapital as ORIGN_BRKR_MKT_CAP, 
			AnnualRevenue as ORIGN_BRKR_ANN_REV, 
			DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
			PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
			FaxNumber as ORIGN_BRKR_FAX_NBR, 
			Ticker as ORIGN_BRKR_TICKER, 
			AMBestRating as ORIGN_BRKR_AM_BEST,
			DomicileRegionName as ORIGN_BRKR_REG, 
			DomicileCountryName as ORIGN_BRKR_CTRY,
			DomicileStateName as ORIGN_BRKR_ST, 
			NAIC as ORIGN_BRKR_NAIC,
			AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
			'' AS SL_Licence_No,
			'' AS SLA_Number,
			EMailAddress,
			Zone,
			getdate() as TRANSACTION_DATE
--'01/01/2001 00:00:00' as TRANSACTION_DATE
FROM EDW_Staging..STG_CBE_Company_premium
WHERE OriginalBrokerFlag = 'Y'
UNION ALL 
		  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
					CompanyName COLLATE DATABASE_DEFAULT AS be_name,
					LegalName as ORIGN_BRKR_LEGAL_NM, 
					AddressName as ORIGN_BRKR_ADDR_NM,
					Address as ORIGN_BRKR_ADDR, 
					PostalCode as ORIGN_BRKR_POSTAL_CD, 
					Fortune500 as ORIGN_BRKR_FORTUNE_500, 
					MarketCapital as ORIGN_BRKR_MKT_CAP, 
					AnnualRevenue as ORIGN_BRKR_ANN_REV, 
					DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
					PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
					FaxNumber as ORIGN_BRKR_FAX_NBR, 
					Ticker as ORIGN_BRKR_TICKER, 
					AMBestRating as ORIGN_BRKR_AM_BEST,
					DomicileRegionName as ORIGN_BRKR_REG, 
					DomicileCountryName as ORIGN_BRKR_CTRY,
					DomicileStateName as ORIGN_BRKR_ST, 
					NAIC as ORIGN_BRKR_NAIC,
					AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
					'' AS SL_Licence_No,
					'' AS SLA_Number,
					EMailAddress,
					Zone,
					getdate() as TRANSACTION_DATE
		--'01/01/2001 00:00:00' as TRANSACTION_DATE
		FROM EDW_Staging.premium_hk.company
		WHERE OriginalBrokerFlag = 'Y'
UNION ALL 
		  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
					CompanyName COLLATE DATABASE_DEFAULT AS be_name,
					LegalName as ORIGN_BRKR_LEGAL_NM, 
					AddressName as ORIGN_BRKR_ADDR_NM,
					Address as ORIGN_BRKR_ADDR, 
					PostalCode as ORIGN_BRKR_POSTAL_CD, 
					Fortune500 as ORIGN_BRKR_FORTUNE_500, 
					MarketCapital as ORIGN_BRKR_MKT_CAP, 
					AnnualRevenue as ORIGN_BRKR_ANN_REV, 
					DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
					PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
					FaxNumber as ORIGN_BRKR_FAX_NBR, 
					Ticker as ORIGN_BRKR_TICKER, 
					AMBestRating as ORIGN_BRKR_AM_BEST,
					DomicileRegionName as ORIGN_BRKR_REG, 
					DomicileCountryName as ORIGN_BRKR_CTRY,
					DomicileStateName as ORIGN_BRKR_ST, 
					NAIC as ORIGN_BRKR_NAIC,
					AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
					'' AS SL_Licence_No,
					'' AS SLA_Number,
					EMailAddress,
					Zone,
					getdate() as TRANSACTION_DATE
		--'01/01/2001 00:00:00' as TRANSACTION_DATE
		FROM EDW_Staging.premium_sg.company
		WHERE OriginalBrokerFlag = 'Y'	
		
		UNION ALL 
		  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
					CompanyName COLLATE DATABASE_DEFAULT AS be_name,
					LegalName as ORIGN_BRKR_LEGAL_NM, 
					AddressName as ORIGN_BRKR_ADDR_NM,
					Address as ORIGN_BRKR_ADDR, 
					PostalCode as ORIGN_BRKR_POSTAL_CD, 
					Fortune500 as ORIGN_BRKR_FORTUNE_500, 
					MarketCapital as ORIGN_BRKR_MKT_CAP, 
					AnnualRevenue as ORIGN_BRKR_ANN_REV, 
					DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
					PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
					FaxNumber as ORIGN_BRKR_FAX_NBR, 
					Ticker as ORIGN_BRKR_TICKER, 
					AMBestRating as ORIGN_BRKR_AM_BEST,
					DomicileRegionName as ORIGN_BRKR_REG, 
					DomicileCountryName as ORIGN_BRKR_CTRY,
					DomicileStateName as ORIGN_BRKR_ST, 
					NAIC as ORIGN_BRKR_NAIC,
					AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
					'' AS SL_Licence_No,
					'' AS SLA_Number,
					EMailAddress,
					Zone,
					getdate() as TRANSACTION_DATE
		--'01/01/2001 00:00:00' as TRANSACTION_DATE
		FROM EDW_Staging.premium_lb.company
		WHERE OriginalBrokerFlag = 'Y'
  
		UNION ALL

		SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
				CompanyName COLLATE DATABASE_DEFAULT AS be_name,
				LegalName as ORIGN_BRKR_LEGAL_NM, 
				AddressName as ORIGN_BRKR_ADDR_NM,
				Address as ORIGN_BRKR_ADDR, 
				PostalCode as ORIGN_BRKR_POSTAL_CD, 
				Fortune500 as ORIGN_BRKR_FORTUNE_500, 
				MarketCapital as ORIGN_BRKR_MKT_CAP, 
				AnnualRevenue as ORIGN_BRKR_ANN_REV, 
				DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
				PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
				FaxNumber as ORIGN_BRKR_FAX_NBR, 
				Ticker as ORIGN_BRKR_TICKER, 
				AMBestRating as ORIGN_BRKR_AM_BEST,
				DomicileRegionName as ORIGN_BRKR_REG, 
				DomicileCountryName as ORIGN_BRKR_CTRY,
				DomicileStateName as ORIGN_BRKR_ST, 
				NAIC as ORIGN_BRKR_NAIC,
				AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
				'' AS SL_Licence_No,
				'' AS SLA_Number,
				EMailAddress,
				Zone,
				GETDATE() as TRANSACTION_DATE
		FROM EDW_Staging.openbox.Company 
		WHERE OriginalBrokerFlag = 'Y'
		
UNION ALL 
  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as ORIGN_BRKR_LEGAL_NM, 
			AddressName as ORIGN_BRKR_ADDR_NM,
			Address as ORIGN_BRKR_ADDR, 
			PostalCode as ORIGN_BRKR_POSTAL_CD, 
			Fortune500 as ORIGN_BRKR_FORTUNE_500, 
			MarketCapital as ORIGN_BRKR_MKT_CAP, 
			AnnualRevenue as ORIGN_BRKR_ANN_REV, 
			DunnandBradstreetNumber as ORIGN_BRKR_D_AND_B, 
			PhoneNumber as ORIGN_BRKR_PHONE_NBR, 
			FaxNumber as ORIGN_BRKR_FAX_NBR, 
			Ticker as ORIGN_BRKR_TICKER, 
			AMBestRating as ORIGN_BRKR_AM_BEST,
			DomicileRegionName as ORIGN_BRKR_REG, 
			DomicileCountryName as ORIGN_BRKR_CTRY,
			DomicileStateName as ORIGN_BRKR_ST, 
			NAIC as ORIGN_BRKR_NAIC,
			AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, RPIIFlag,
			'' AS SL_Licence_No,
			'' AS SLA_Number,
			EMailAddress,
			Zone,
			getdate() as TRANSACTION_DATE
--'01/01/2001 00:00:00' as TRANSACTION_DATE
FROM EDW_Staging.premium_au.Company
WHERE OriginalBrokerFlag = 'Y'


