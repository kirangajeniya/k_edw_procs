
CREATE VIEW kalido.att_RSC
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as RSC_LEGAL_NM, 
			AddressName as RSC_ADDR_NM,
			Address as RSC_ADDR, 
			PostalCode as RSC_POSTAL_CD, 
			Fortune500 as RSC__FORTUNE_500, 
			MarketCapital as RSC_MKT_CAP, 
			AnnualRevenue as RSC_ANN_REV, 
			DunnandBradstreetNumber as RSC_D_AND_B, 
			PhoneNumber as RSC_PHONE_NBR, 
			FaxNumber as RSC_FAX_NBR, 
			Ticker as RSC_TICKER, 
			AMBestRating as RSC_AM_BEST,
			DomicileRegionName as RSC_REG, 
			DomicileCountryName as RSC_OTRY, 
			DomicileStateName as RSC_ST, 
			NAIC as RSC_NAIC
    FROM    edw_staging.genius.Company 
            WHERE RSCBrokerFlag = 'Y'
			

