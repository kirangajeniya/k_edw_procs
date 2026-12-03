

CREATE VIEW [SSIS].[vw_TIRS_Claim_FinalDisposition]
AS

SELECT FNL_DSP_CD,FNL_DSP_NAME

FROM
(
	SELECT 
	CONVERT(VARCHAR(200),clm_final_disp_cd) AS FNL_DSP_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(final_disp_text)),''),'Uncoded') AS FNL_DSP_NAME
	,ROW_NUMBER()OVER (PARTITION BY clm_final_disp_cd ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  clm_final_disp_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS FNL_DSP_CD,'Uncoded' AS FNL_DSP_NAME---default values



