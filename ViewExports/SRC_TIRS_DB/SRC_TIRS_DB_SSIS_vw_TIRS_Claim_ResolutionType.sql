



CREATE VIEW [SSIS].[vw_TIRS_Claim_ResolutionType]
AS

SELECT RES_TYP_CD,RES_TYP_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(disputed_type)) AS RES_TYP_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(disputed_type_text)),''),'Uncoded') AS RES_TYP_NAME
	,ROW_NUMBER()OVER (PARTITION BY disputed_type ORDER BY clm_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CLM_Master 
	WHERE  LEN(ISNULL(disputed_type,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS RES_TYP_CD,'Uncoded' AS RES_TYP_NAME---default values





