





CREATE VIEW [SSIS].[vw_TIRS_UW_TreatyFacultative]
AS

SELECT TRTY_FAC_CD,TRTY_FAC_NAME







FROM
(
	SELECT 
	LTRIM(RTRIM(trty_or_fac_flg)) AS TRTY_FAC_CD
	--,CASE WHEN LEN(ISNULL(trty_or_fac_text,''))=0 THEN 'Uncoded' ELSE trty_or_fac_text END AS TRTY_FAC_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(trty_or_fac_text)),''),'Uncoded') AS TRTY_FAC_NAME
	,ROW_NUMBER()OVER (PARTITION BY trty_or_fac_flg ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(trty_or_fac_flg,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS TRTY_FAC_CD,'Uncoded' AS TRTY_FAC_NAME---default values








