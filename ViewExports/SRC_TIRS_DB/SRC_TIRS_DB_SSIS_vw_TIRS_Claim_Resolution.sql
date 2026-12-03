


CREATE VIEW [SSIS].[vw_TIRS_Claim_Resolution]
AS

SELECT CLM_RES_CD,CLM_RES_NAME
FROM
(
	SELECT 
	CONVERT(VARCHAR(200),disputed_resoln_cd) AS CLM_RES_CD
	,CONVERT(VARCHAR(200),ISNULL(NULLIF(LTRIM(RTRIM(disputed_resoln_text)),''),'Uncoded')) AS CLM_RES_NAME
	,ROW_NUMBER()OVER (PARTITION BY disputed_resoln_cd ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  disputed_resoln_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS CLM_RES_CD,'Uncoded' AS CLM_RES_NAME---default values




