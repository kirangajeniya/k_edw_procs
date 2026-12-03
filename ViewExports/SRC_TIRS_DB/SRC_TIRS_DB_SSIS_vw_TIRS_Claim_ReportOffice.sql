



CREATE VIEW [SSIS].[vw_TIRS_Claim_ReportOffice]
AS

SELECT RPRT_OFF_CD,RPRT_OFF_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(rpt_ofc_cd)) AS RPRT_OFF_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(rpt_ofc_nm)),''),'Uncoded') AS RPRT_OFF_NAME
	,ROW_NUMBER()OVER (PARTITION BY rpt_ofc_cd ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  LEN(ISNULL(rpt_ofc_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RPRT_OFF_CD,'Uncoded' AS RPRT_OFF_NAME---default values




