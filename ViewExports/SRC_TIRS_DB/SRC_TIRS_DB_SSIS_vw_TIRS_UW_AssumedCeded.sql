

CREATE VIEW [SSIS].[vw_TIRS_UW_AssumedCeded]
AS

SELECT ASSM_CEDED_CD,ASSM_CEDED_NAME

FROM
(
	SELECT 
	LTRIM(RTRIM(assumed_ceded_flg)) AS ASSM_CEDED_CD
	,CASE LTRIM(RTRIM(assumed_ceded_flg)) WHEN 'A' THEN 'Assumed' WHEN 'C' THEN 'Ceded' ELSE 'Uncoded' END AS ASSM_CEDED_NAME
	,ROW_NUMBER()OVER (PARTITION BY assumed_ceded_flg ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General 
	WHERE  LEN(ISNULL(assumed_ceded_flg,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS ASSM_CEDED_CD,'Uncoded' AS ASSM_CEDED_NAME---default values



