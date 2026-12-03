CREATE VIEW SSIS.vw_LLYDS_ASSMD_UW_OriginalCurrency


AS

SELECT
CONVERT(VARCHAR(200),LTRIM(RTRIM(SCCY)) ) AS  OrigCurrencyCode,
CONVERT(VARCHAR(200),COALESCE(NULLIF(LTRIM(RTRIM(SDESCRIPTION
)),''),'Uncoded')) AS  OrigCurrencyName

FROM
SRC_LLOYDS_DB.dbo.Currency

WHERE NOT EXISTS (
						SELECT 1 FROM Edw_Staging.dbo.TIRS_STG_CBE_OriginalCurrency stg
						WHERE stg.OrigCurrencyCode=LTRIM(RTRIM(SCCY))
					)
			
