

CREATE VIEW [SSIS].[vw_TIRS_UW_MAP_ExchangeRate]
AS


	SELECT 
	LTRIM(RTRIM(curr_cd)) AS CurrencyCode
	,ISNULL(NULLIF(LTRIM(RTRIM(curr_nm)),''),'Uncoded') AS CurrencyName
	,ISNULL(NULLIF(LTRIM(RTRIM(curr_iso_cd)),''),'-9999') AS CurrencyISOCode
	,ISNULL(NULLIF(LTRIM(RTRIM(country_cd)),''),'-9999') AS CountryCode
	,ISNULL(NULLIF(LTRIM(RTRIM(xch_rt)),''),'-9999') AS ExchangeRate
	,CASE WHEN NULLIF(LTRIM(RTRIM(CONVERT(char(16),xch_rt_dt,20))),'') IS NULL THEN '1900M00' 
		ELSE LEFT(LTRIM(RTRIM(convert(char(16),xch_rt_dt,20))),4) + 'M' + SUBSTRING(LTRIM(RTRIM(convert(char(16),xch_rt_dt,20))),6,2) END AS Kalido_Date
	FROM SRC_TIRS_DB.dbo.xrf_curr_cds

	WHERE  LEN(ISNULL(curr_cd,'')) <> 0



UNION

SELECT '-9999' AS CurrencyCode,
'Uncoded' AS CurrencyName,--check default
'-9999' AS CurrencyISOCode,
'-9999' AS CountryCode,
'-9999' AS ExchangeRate,
'1900M00' AS Kalido_Dat



