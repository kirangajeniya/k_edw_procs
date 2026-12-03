



CREATE VIEW [SSIS].[vw_TIRS_UW_ContractType]
AS

SELECT CNTRCT_TYP_CD,CNTRCT_TYP_NAME






FROM
(
	SELECT 
	LTRIM(RTRIM(trty_or_fac_flg)) AS CNTRCT_TYP_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(trty_or_fac_text)),''),'Uncoded') AS CNTRCT_TYP_NAME
	,ROW_NUMBER()OVER (PARTITION BY trty_or_fac_flg ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(trty_or_fac_flg,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS CNTRCT_TYP_CD,'Uncoded' AS CNTRCT_TYP_NAME---default values





