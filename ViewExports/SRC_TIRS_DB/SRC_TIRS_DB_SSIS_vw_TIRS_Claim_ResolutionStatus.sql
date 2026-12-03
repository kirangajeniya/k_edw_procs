


CREATE VIEW [SSIS].[vw_TIRS_Claim_ResolutionStatus]
AS

SELECT RES_STATUS_CD,RES_STATUS_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(disputed_status)) AS RES_STATUS_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(disputed_status)),''),'Uncoded') AS RES_STATUS_NAME
	,ROW_NUMBER()OVER (PARTITION BY disputed_status ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  LEN(ISNULL(disputed_status,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RES_STATUS_CD,'Uncoded' AS RES_STATUS_NAME---default values




