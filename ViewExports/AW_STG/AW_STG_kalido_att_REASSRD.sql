
CREATE VIEW kalido.att_REASSRD
AS
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
                                    --,SL_Licence_No
                                    --,SLA_Number
       NULL AS REASSURED_GENERAL_1, -- Check this bucket with Neil
       NULL AS REASSURED_GENERAL_2, -- Check this bucket with Neil
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
--,REASSRD_NFP_FLG

FROM edw_staging.genius.Company
WHERE ReassuredFlag = 'Y'
UNION ALL
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
                                    --,SL_Licence_No
                                    --,SLA_Number
       NULL AS REASSURED_GENERAL_1, -- Check this bucket with Neil
       NULL AS REASSURED_GENERAL_2, -- Check this bucket with Neil
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
--,REASSRD_NFP_FLG

FROM EDW_Staging..STG_CBE_Company_Premium
WHERE ReassuredFlag = 'Y'
UNION ALL
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
                                    --,SL_Licence_No
                                    --,SLA_Number
       NULL AS REASSURED_GENERAL_1, -- 
       NULL AS REASSURED_GENERAL_2, -- 
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
--,REASSRD_NFP_FLG

FROM EDW_Staging.premium_hk.company
WHERE ReassuredFlag = 'Y'

UNION ALL
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
                                    --,SL_Licence_No
                                    --,SLA_Number
       NULL AS REASSURED_GENERAL_1, -- 
       NULL AS REASSURED_GENERAL_2, -- 
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
--,REASSRD_NFP_FLG

FROM EDW_Staging.premium_sg.company
WHERE ReassuredFlag = 'Y'

UNION ALL
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
                                    --,SL_Licence_No
                                    --,SLA_Number
       NULL AS REASSURED_GENERAL_1, -- 
       NULL AS REASSURED_GENERAL_2, -- 
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
--,REASSRD_NFP_FLG

FROM EDW_Staging.premium_lb.company
WHERE ReassuredFlag = 'Y'

UNION ALL

	SELECT
		CompanyCode				COLLATE DATABASE_DEFAULT AS		be_cd,
		CompanyName				COLLATE DATABASE_DEFAULT AS		be_name,
		LegalName				COLLATE DATABASE_DEFAULT AS		REASSRD_LEGAL_NM,
		AddressName				COLLATE DATABASE_DEFAULT AS		REASSRD_ADDR_NM,
		Address					COLLATE DATABASE_DEFAULT AS		REASSRD_ADDR,
		PostalCode				COLLATE DATABASE_DEFAULT AS		REASSRD_POSTAL_CD,
		Fortune500				COLLATE DATABASE_DEFAULT AS		REASSRD_FORTUNE_500,
		MarketCapital			COLLATE DATABASE_DEFAULT AS		REASSRD_MKT_CAP,
		AnnualRevenue			COLLATE DATABASE_DEFAULT AS		REASSRD_ANN_REV,
		DunnandBradstreetNumber	COLLATE DATABASE_DEFAULT AS		REASSRD_D_AND_B,
		PhoneNumber				COLLATE DATABASE_DEFAULT AS		REASSRD_PHONE_NBR,
		FaxNumber				COLLATE DATABASE_DEFAULT AS		REASSRD_FAX_NBR,
		Ticker					COLLATE DATABASE_DEFAULT AS		REASSRD_TICKER,
		AMBestRating			COLLATE DATABASE_DEFAULT AS		REASSRD_AM_BEST,
		DomicileRegionName		COLLATE DATABASE_DEFAULT AS		REASSRD_REG,
		DomicileCountryName		COLLATE DATABASE_DEFAULT AS		REASSRD_CTRY,
		DomicileStateName		COLLATE DATABASE_DEFAULT AS		REASSRD_ST,
		NAIC					COLLATE DATABASE_DEFAULT AS		REASSRD_NAIC,
		CASE	WHEN	RPIIFlag IS NULL
        THEN	'N'
		ELSE	RPIIFlag	END	COLLATE DATABASE_DEFAULT AS		REASSURED_RPII_FLAG,
		''												 AS		REASSURED_GENERAL_1,
		''												 AS		REASSURED_GENERAL_2,
		ISNULL(TotRevenue, '0')	COLLATE DATABASE_DEFAULT AS		REASSURED_TOTAL_REVENUE
	FROM
		edw_staging.openbox.Company
	WHERE
		ReassuredFlag = 'Y'

UNION ALL
SELECT CompanyCode COLLATE DATABASE_DEFAULT AS be_cd,
       CompanyName COLLATE DATABASE_DEFAULT AS be_name,
       LegalName AS REASSRD_LEGAL_NM,
       AddressName AS REASSRD_ADDR_NM,
       Address AS REASSRD_ADDR,
       PostalCode AS REASSRD_POSTAL_CD,
       Fortune500 AS REASSRD_FORTUNE_500,
       MarketCapital AS REASSRD_MKT_CAP,
       AnnualRevenue AS REASSRD_ANN_REV,
       DunnandBradstreetNumber AS REASSRD_D_AND_B,
       PhoneNumber AS REASSRD_PHONE_NBR,
       FaxNumber AS REASSRD_FAX_NBR,
       Ticker AS REASSRD_TICKER,
       AMBestRating AS REASSRD_AM_BEST,
       DomicileRegionName AS REASSRD_REG,
       DomicileCountryName AS REASSRD_CTRY,
       DomicileStateName AS REASSRD_ST,
       NAIC AS REASSRD_NAIC,
       CASE
           WHEN RPIIFlag IS NULL THEN
               'N'
           ELSE
               RPIIFlag
       END AS REASSURED_RPII_FLAG,
       NULL AS REASSURED_GENERAL_1, 
       NULL AS REASSURED_GENERAL_2, 
       ISNULL(TotRevenue, '0') AS REASSURED_TOTAL_REVENUE
FROM EDW_Staging.premium_au.Company
WHERE ReassuredFlag = 'Y'

