





CREATE VIEW [SSIS].[vw_TIRS_UW_SunsetClause]
AS

SELECT SUNST_CLSE_CD,SUNST_CLSE_NAME







FROM
(
	SELECT 
	CONVERT(VARCHAR(200),sunset_clause_cd) AS SUNST_CLSE_CD
	---,CASE WHEN LEN(ISNULL(sunset_clause_text,''))=0 THEN 'Uncoded' ELSE sunset_clause_text END AS SUNST_CLSE_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(sunset_clause_text)),''),'Uncoded') AS SUNST_CLSE_NAME
	,ROW_NUMBER()OVER (PARTITION BY sunset_clause_cd ORDER BY uw_03subjbus_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus
 
	WHERE  sunset_clause_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS SUNST_CLSE_CD,'Uncoded' AS SUNST_CLSE_NAME--default values




