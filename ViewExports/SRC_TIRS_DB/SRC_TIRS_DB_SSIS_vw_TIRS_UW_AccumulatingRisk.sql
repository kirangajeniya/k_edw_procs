


CREATE VIEW [SSIS].[vw_TIRS_UW_AccumulatingRisk]
AS

SELECT ACCML_RSK_CD,ACCML_RSK_NAME



FROM
(
	SELECT 
	LTRIM(RTRIM(accum_risk_cd)) AS ACCML_RSK_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(accum_risk_text)),''),'Uncoded') AS ACCML_RSK_NAME
	,ROW_NUMBER()OVER (PARTITION BY accum_risk_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(accum_risk_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS ACCML_RSK_CD,'Uncoded' AS ACCML_RSK_NAME---default values




