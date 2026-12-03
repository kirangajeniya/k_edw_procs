

CREATE VIEW [SSIS].[vw_TIRS_UW_RateBasis]
AS

SELECT RT_BASIS_CD,RT_BASIS_NAME






FROM
(
	SELECT 
	CONVERT(VARCHAR(200),prem_rt_basis_cd) AS RT_BASIS_CD
	---,CASE WHEN LEN(ISNULL(prem_rt_basis_text,''))=0 THEN 'Uncoded' ELSE prem_rt_basis_text END AS RT_BASIS_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(prem_rt_basis_text)),''),'Uncoded') AS RT_BASIS_NAME
	,ROW_NUMBER()OVER (PARTITION BY prem_rt_basis_cd ORDER BY uw_03subjbus_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus
 
	WHERE  prem_rt_basis_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RT_BASIS_CD,'Uncoded' AS RT_BASIS_NAME---default values

