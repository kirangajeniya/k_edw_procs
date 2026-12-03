
CREATE VIEW kalido.att_SETT_COMP
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as SETT_LEGAL_NM, 
			AddressName as SETT_ADDR_NM,
			Address as SETT_ADDR, 
			PostalCode as SETT_POSTAL_CD, 
			Fortune500 as SETT_FORTUNE_500, 
			MarketCapital as SETT_MKT_CAP, 
			AnnualRevenue as SETT_ANN_REV, 
			DunnandBradstreetNumber as SETT_D_AND_B, 
			PhoneNumber as SETT_PHONE_NBR, 
			FaxNumber as SETT_FAX_NBR, 
			Ticker as SETT_TICKER, 
			AMBestRating as SETT_AM_BEST,
			DomicileRegionName as SETT_REG, 
			DomicileCountryName as SETT_CTRY, 
			DomicileStateName as SETT_ST
    FROM    edw_staging.genius.Company
	WHERE SettlementFlag = 'y'
	UNION ALL 
	  SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as SETT_LEGAL_NM, 
			AddressName as SETT_ADDR_NM,
			Address as SETT_ADDR, 
			PostalCode as SETT_POSTAL_CD, 
			Fortune500 as SETT_FORTUNE_500, 
			MarketCapital as SETT_MKT_CAP, 
			AnnualRevenue as SETT_ANN_REV, 
			DunnandBradstreetNumber as SETT_D_AND_B, 
			PhoneNumber as SETT_PHONE_NBR, 
			FaxNumber as SETT_FAX_NBR, 
			Ticker as SETT_TICKER, 
			AMBestRating as SETT_AM_BEST,
			DomicileRegionName as SETT_REG, 
			DomicileCountryName as SETT_CTRY, 
			DomicileStateName as SETT_ST
    FROM    EDW_Staging..STG_CBE_Company_premium
	WHERE SettlementFlag = 'y'
    

