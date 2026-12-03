





CREATE VIEW [SSIS].[vw_TIRS_UW_ReportingOffice]
AS

SELECT RPT_OFF_CD,RPT_OFF_NAME





FROM
(
	SELECT 
	LTRIM(RTRIM(rpt_ofc_cd)) AS RPT_OFF_CD
	--,CASE WHEN LEN(ISNULL(rpt_ofc_nm,''))=0 THEN 'Uncoded' ELSE rpt_ofc_nm END AS RPT_OFF_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(rpt_ofc_nm)),''),'Uncoded') AS RPT_OFF_NAME
	,ROW_NUMBER()OVER (PARTITION BY rpt_ofc_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(rpt_ofc_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RPT_OFF_CD,'Uncoded' AS RPT_OFF_NAME---default values







