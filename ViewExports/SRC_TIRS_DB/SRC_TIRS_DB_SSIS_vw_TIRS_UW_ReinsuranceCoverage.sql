





CREATE VIEW [SSIS].[vw_TIRS_UW_ReinsuranceCoverage]
AS

SELECT RI_COV_CD,RI_COV_NAME






FROM
(
	SELECT 
	CONVERT(VARCHAR(200),coverage_cd) AS RI_COV_CD
	---,CASE WHEN LEN(ISNULL(coverage_text,''))=0 THEN 'Uncoded' ELSE coverage_text END AS RI_COV_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(coverage_text)),''),'Uncoded') AS RI_COV_NAME
	,ROW_NUMBER()OVER (PARTITION BY coverage_cd ORDER BY uw_03subjbus_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus
 
	WHERE  coverage_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RI_COV_CD,'Uncoded' AS RI_COV_NAME---default values




