

CREATE VIEW [SSIS].[vw_TIRS_Claim_ResolutionReason]
AS

SELECT RES_RSN_CD,RES_RSN_NAME
FROM
(
	SELECT 
	CONVERT(VARCHAR(200),disputed_reason_cd) AS RES_RSN_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(disputed_reason_text)),''),'Uncoded') AS RES_RSN_NAME
	,ROW_NUMBER()OVER (PARTITION BY disputed_reason_cd ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  disputed_reason_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RES_RSN_CD,'Uncoded' AS RES_RSN_NAME---default values



